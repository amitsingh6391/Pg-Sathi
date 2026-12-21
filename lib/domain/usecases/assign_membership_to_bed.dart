import 'dart:developer';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../data/services/membership_notification_service.dart';
import '../core/core.dart';
import '../entities/membership.dart';
import '../entities/payment.dart';
import '../entities/payment_breakdown.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/membership_failures.dart';
import '../failures/bed_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/payment_repository.dart';
import '../repositories/room_repository.dart';
import '../repositories/user_repository.dart';
import '../repositories/whatsapp_notification_repository.dart';
import 'generate_invoice.dart';

/// Assigns a resident to a bed.
///
/// A bed holds one active or reserved stay at a time. Conflicts are checked
/// by bed id. The monthly rent comes from the bed. When cash or UPI is
/// received, a payment record and invoice are created. The resident is
/// notified when the stay is assigned.
class AssignMembershipToBed
    implements UseCase<Membership, AssignMembershipToBedParams> {
  const AssignMembershipToBed({
    required this.membershipRepository,
    required this.roomRepository,
    required this.userRepository,
    required this.libraryRepository,
    required this.paymentRepository,
    this.generateInvoice,
    this.notificationService,
    this.whatsAppNotificationRepository,
  });

  final MembershipRepository membershipRepository;
  final RoomRepository roomRepository;
  final UserRepository userRepository;
  final LibraryRepository libraryRepository;
  final PaymentRepository paymentRepository;
  final GenerateInvoice? generateInvoice;
  final MembershipNotificationService? notificationService;
  final WhatsAppNotificationRepository? whatsAppNotificationRepository;

  @override
  Future<Either<Failure, Membership>> call(
    AssignMembershipToBedParams params,
  ) async {
    final validationError = _validate(params);
    if (validationError != null) {
      return Left(validationError);
    }

    // Independent reads, run in one parallel round.
    final roomsFuture = roomRepository.getRoomsByLibrary(params.libraryId);
    final bedsFuture = roomRepository.getBedsByLibrary(params.libraryId);
    final studentFuture = userRepository.getUserByPhone(params.studentPhone);
    final activeFuture = membershipRepository
        .getActiveAndReservedMembershipsForLibrary(params.libraryId);

    final roomsResult = await roomsFuture;
    final bedsResult = await bedsFuture;

    final rooms = roomsResult.fold<List<PgRoom>?>((_) => null, (r) => r);
    final beds = bedsResult.fold<List<PgBed>?>((_) => null, (b) => b);
    if (rooms == null) {
      return roomsResult.fold(
        (f) => Left(f),
        (_) => const Left(
          InvalidMembershipDataFailure(message: 'Rooms could not be loaded'),
        ),
      );
    }
    if (beds == null) {
      return bedsResult.fold(
        (f) => Left(f),
        (_) => const Left(
          InvalidMembershipDataFailure(message: 'Beds could not be loaded'),
        ),
      );
    }

    final bed = beds.where((b) => b.id == params.bedId).firstOrNull;
    if (bed == null) {
      return const Left(InvalidMembershipDataFailure(message: 'Bed not found'));
    }
    if (!bed.isActive) {
      return const Left(
        InvalidMembershipDataFailure(message: 'Bed is not active'),
      );
    }
    final room = rooms.where((r) => r.id == bed.roomId).firstOrNull;
    if (room == null) {
      return const Left(
        InvalidMembershipDataFailure(message: 'Room not found'),
      );
    }
    final bedLabel = bedLabelFor(room.roomNumber, bed.bedNumber);

    final studentResult = await studentFuture;
    String? userId;
    if (studentResult.isRight()) {
      userId = studentResult.getOrElse(() => null)?.id;
    }

    final effectiveStartDate = params.startDate ?? DateTime.now();

    // Conflict check by bed id. A new stay may start after the current one ends.
    final activeResult = await activeFuture;
    final activeMemberships = activeResult.fold<List<Membership>?>(
      (_) => null,
      (m) => m,
    );
    if (activeMemberships == null) {
      return activeResult.fold(
        (f) => Left(f),
        (_) => const Left(
          InvalidMembershipDataFailure(
            message: 'Could not check bed availability',
          ),
        ),
      );
    }
    final conflict = activeMemberships
        .where(
          (m) =>
              m.bedId == params.bedId &&
              (m.status == MembershipStatus.active ||
                  m.status == MembershipStatus.pendingPayment) &&
              effectiveStartDate.isBefore(m.endDate) &&
              m.id != params.excludeMembershipId,
        )
        .firstOrNull;
    if (conflict != null) {
      final endDateStr = conflict.endDate.toString().split(' ')[0];
      return Left(
        BedAlreadyOccupiedFailure(
          message:
              'This bed is already occupied until $endDateStr. Please select a different bed or set a start date after the current stay ends.',
        ),
      );
    }

    final now = DateTime.now();
    final todayOnly = DateTime(now.year, now.month, now.day);
    final endDateOnly = DateTime(
      params.expiryDate.year,
      params.expiryDate.month,
      params.expiryDate.day,
    );
    final isAlreadyExpired = todayOnly.isAfter(endDateOnly);

    final hasPartialPayment =
        params.paymentBreakdown != null &&
        params.paymentBreakdown!.amountPaid > 0;
    final hasRemainingBalance =
        params.paymentBreakdown != null &&
        params.paymentBreakdown!.amountRemaining > 0;

    // A bed request awaiting approval is never paid yet; its payment record and
    // invoice are created when the owner approves it.
    final isBedRequest =
        params.statusOverride == MembershipStatus.pendingApproval;

    final paymentStatus = isBedRequest
        ? MembershipPaymentStatus.pending
        : params.markCashReceived
        ? MembershipPaymentStatus.markedPaid
        : (hasPartialPayment && hasRemainingBalance
              ? MembershipPaymentStatus.pending
              : (hasPartialPayment
                    ? MembershipPaymentStatus.markedPaid
                    : MembershipPaymentStatus.pending));

    // Already-expired stays are saved as expired so they don't show as occupied.
    final membershipStatus =
        params.statusOverride ??
        (isAlreadyExpired
            ? MembershipStatus.expired
            : (params.markCashReceived || hasPartialPayment
                  ? MembershipStatus.active
                  : MembershipStatus.pendingPayment));

    final membership = Membership(
      id: params.membershipId,
      userId: userId,
      studentName: userId == null ? params.studentName : null,
      libraryId: params.libraryId,
      plan: params.plan,
      startDate: effectiveStartDate,
      endDate: params.expiryDate,
      status: membershipStatus,
      phoneNumber: params.studentPhone,
      roomId: room.id,
      bedId: bed.id,
      bedLabel: bedLabel,
      monthlyRent: bed.monthlyRent,
      createdAt: DateTime.now(),
      paymentMethod: params.paymentMethod,
      paymentStatus: paymentStatus,
      paymentBreakdown: params.paymentBreakdown,
      upiTransactionId: params.upiTransactionId,
      assignedByOwner: userId == null,
      customDurationDays: params.customDurationDays,
      customDurationMonths: params.customDurationMonths,
    );

    final createResult = await membershipRepository.createMembership(
      membership,
    );

    return createResult.fold((failure) => Left(failure), (
      savedMembership,
    ) async {
      // Reassigning from an expired stay releases its bed so it leaves the
      // Expired list.
      if (params.excludeMembershipId != null) {
        final oldResult = await membershipRepository.getMembershipById(
          params.excludeMembershipId!,
        );
        await oldResult.fold((_) async {}, (oldMembership) async {
          if (oldMembership.status == MembershipStatus.expired ||
              oldMembership.status == MembershipStatus.cancelled) {
            await membershipRepository.updateMembership(
              oldMembership.clearBed(),
            );
          }
        });
      }

      final shouldCreatePayment =
          !isBedRequest &&
          ((params.markCashReceived &&
                  (params.paymentMethod == PaymentMode.cash ||
                      params.paymentMethod == PaymentMode.upi)) ||
              hasPartialPayment);

      if (!shouldCreatePayment) {
        _notifyStudent(savedMembership, params.libraryId, bedLabel);
        return Right(savedMembership);
      }

      final libraryResult = await libraryRepository.getLibraryById(
        params.libraryId,
      );
      return libraryResult.fold((failure) => Left(failure), (library) async {
        if (library == null) {
          return const Left(
            InvalidMembershipDataFailure(message: 'Library not found'),
          );
        }

        // For partial payments use amountPaid. When cash is received with a
        // discount and nothing paid in parts, use the full discounted amount.
        final paymentAmount = params.paymentBreakdown != null
            ? (params.markCashReceived &&
                      params.paymentBreakdown!.amountPaid == 0
                  ? params.paymentBreakdown!.totalAmount
                  : params.paymentBreakdown!.amountPaid)
            : _calculateFullPaymentAmount(savedMembership, bed.monthlyRent);

        final createdPayment = params.paymentMethod == PaymentMode.upi
            ? Payment.createUpiPayment(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                membershipId: savedMembership.id,
                userId: userId ?? '',
                libraryId: params.libraryId,
                amount: paymentAmount,
                createdAt: params.paymentReceivedDate,
              )
            : Payment.createCashPayment(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                membershipId: savedMembership.id,
                userId: userId ?? '',
                libraryId: params.libraryId,
                amount: paymentAmount,
                createdAt: params.paymentReceivedDate,
              );

        // Approve immediately when cash is received or a partial payment is
        // recorded, so it counts in revenue but not in pending approvals.
        final payment = (params.markCashReceived || hasPartialPayment)
            ? (params.paymentMethod == PaymentMode.upi
                  ? createdPayment.approveUpiPayment(
                      library.ownerId,
                      approvalDate: params.paymentReceivedDate,
                    )
                  : createdPayment.approveCashPayment(
                      library.ownerId,
                      approvalDate: params.paymentReceivedDate,
                    ))
            : createdPayment;

        final savePaymentResult = await paymentRepository.createPayment(
          payment,
        );
        if (savePaymentResult.isLeft()) {
          // Don't fail the assignment if the payment record can't be saved.
          log(
            'AssignMembershipToBed: Failed to create payment record - ${savePaymentResult.fold((l) => l.message, (r) => '')}',
          );
        } else {
          final savedPayment = savePaymentResult.getOrElse(() => throw Error());

          if (generateInvoice != null && paymentAmount > 0) {
            final invoiceResult = await generateInvoice!(
              GenerateInvoiceParams(
                membershipId: savedMembership.id,
                paymentId: savedPayment.id,
                paymentDate: params.paymentReceivedDate ?? DateTime.now(),
                amountPaid: paymentAmount,
                currency: payment.currency,
              ),
            );
            invoiceResult.fold(
              (failure) => log(
                'AssignMembershipToBed: Invoice generation failed - ${failure.message}',
              ),
              (inv) {
                if (whatsAppNotificationRepository != null) {
                  whatsAppNotificationRepository!.sendInvoiceWhatsApp(inv);
                }
              },
            );
          }
        }

        _notifyStudent(
          savedMembership,
          params.libraryId,
          bedLabel,
          libraryName: library.name,
        );
        return Right(savedMembership);
      });
    });
  }

  /// Notifies the resident about the bed. Fire-and-forget: failures are ignored.
  void _notifyStudent(
    Membership membership,
    String libraryId,
    String bedLabel, {
    String? libraryName,
  }) {
    if (membership.userId == null || notificationService == null) return;
    // A pending request is not an assignment; the resident hears back on
    // approval or rejection.
    if (membership.status == MembershipStatus.pendingApproval) return;

    () async {
      try {
        var name = libraryName;
        if (name == null) {
          final libraryResult = await libraryRepository.getLibraryById(
            libraryId,
          );
          name = libraryResult.fold((_) => null, (lib) => lib?.name);
        }
        if (name == null) return;
        await notificationService?.notifyStudentBedAssigned(
          studentId: membership.userId!,
          libraryName: name,
          bedLabel: bedLabel,
          membershipId: membership.id,
          isActive: membership.status == MembershipStatus.active,
        );
      } catch (_) {
        // Non-critical.
      }
    }();
  }

  Failure? _validate(AssignMembershipToBedParams params) {
    if (params.studentPhone.trim().isEmpty) {
      return const InvalidMembershipDataFailure(
        message: 'Student phone number is required',
      );
    }
    if (params.bedId.trim().isEmpty) {
      return const InvalidMembershipDataFailure(
        message: 'Bed must be selected',
      );
    }
    final effectiveStartDate = params.startDate ?? DateTime.now();
    if (params.expiryDate.isBefore(effectiveStartDate)) {
      return const InvalidExpiryDateFailure(
        message: 'Expiry date must be after start date',
      );
    }
    if (params.paymentBreakdown != null) {
      if (params.paymentBreakdown!.amountPaid < 0 ||
          params.paymentBreakdown!.amountRemaining < 0) {
        return const InvalidMembershipDataFailure(
          message: 'Payment amounts cannot be negative',
        );
      }
      final total =
          params.paymentBreakdown!.amountPaid +
          params.paymentBreakdown!.amountRemaining;
      if (total <= 0) {
        return const InvalidMembershipDataFailure(
          message: 'Total payment amount must be greater than zero',
        );
      }
    }
    return null;
  }

  /// Full payment for the stay: bed rent times months.
  double _calculateFullPaymentAmount(
    Membership membership,
    double monthlyRent,
  ) {
    final months = membership.effectiveDurationInDays / 30.0;
    return monthlyRent * months;
  }
}

/// Parameters for [AssignMembershipToBed].
class AssignMembershipToBedParams extends Equatable {
  const AssignMembershipToBedParams({
    required this.membershipId,
    required this.libraryId,
    required this.studentPhone,
    required this.bedId,
    required this.expiryDate,
    required this.plan,
    this.studentName,
    this.paymentMethod,
    this.paymentBreakdown,
    this.upiTransactionId,
    this.markCashReceived = false,
    this.startDate,
    this.customDurationDays,
    this.customDurationMonths,
    this.excludeMembershipId,
    this.paymentReceivedDate,
    this.statusOverride,
  });

  final String membershipId;
  final String libraryId;
  final String studentPhone;
  final String? studentName;
  final String bedId;

  /// UPI reference entered by a resident on a bed request.
  final String? upiTransactionId;
  final DateTime expiryDate;
  final MembershipPlan plan;

  /// Custom start date (defaults to now). Past dates are allowed.
  final DateTime? startDate;

  /// Custom duration in days (overrides plan duration if set).
  final int? customDurationDays;

  /// Custom duration in months (overrides plan duration if set).
  final int? customDurationMonths;

  /// Payment method chosen during assignment (cash/upi).
  final PaymentMode? paymentMethod;

  /// Payment breakdown for partial payments. If null, full payment is expected.
  final PaymentBreakdown? paymentBreakdown;

  /// Whether cash is marked as received immediately (membership becomes active).
  final bool markCashReceived;

  /// Membership to ignore in the conflict check (reassigning from an expired stay).
  final String? excludeMembershipId;

  /// Date payment was received (defaults to now).
  final DateTime? paymentReceivedDate;

  /// Overrides the computed status. Set to [MembershipStatus.pendingApproval]
  /// for resident bed requests.
  final MembershipStatus? statusOverride;

  @override
  List<Object?> get props => [
    membershipId,
    libraryId,
    studentPhone,
    studentName,
    bedId,
    upiTransactionId,
    expiryDate,
    plan,
    startDate,
    customDurationDays,
    customDurationMonths,
    paymentMethod,
    paymentBreakdown,
    markCashReceived,
    excludeMembershipId,
    paymentReceivedDate,
    statusOverride,
  ];
}

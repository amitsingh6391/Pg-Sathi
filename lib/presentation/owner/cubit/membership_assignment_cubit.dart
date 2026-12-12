import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/analytics_service.dart';
import '../../../domain/core/failure.dart';
import '../../../domain/entities/membership.dart';
import '../../../domain/entities/payment.dart';
import '../../../domain/entities/payment_breakdown.dart';
import '../../../domain/repositories/membership_repository.dart';
import '../../../domain/repositories/room_repository.dart';
import '../../../domain/usecases/assign_membership_to_bed.dart';
import '../../../domain/usecases/update_membership.dart';
import '../../../domain/usecases/validate_seat_limit.dart';
import 'membership_assignment_state.dart';

/// Cubit for the owner's bed-first membership assignment flow.
///
/// Loads rooms, beds and current stays of the PG, lets the owner pick a bed,
/// then assigns a stay on that bed. Pricing comes from the bed's rent.
class MembershipAssignmentCubit extends Cubit<MembershipAssignmentState> {
  MembershipAssignmentCubit({
    required this.assignMembershipToBed,
    required this.updateMembership,
    required this.membershipRepository,
    required this.roomRepository,
    required this.analyticsService,
    required this.validateSeatLimit,
  }) : super(const MembershipAssignmentState());

  final AssignMembershipToBed assignMembershipToBed;
  final UpdateMembership updateMembership;
  final MembershipRepository membershipRepository;
  final RoomRepository roomRepository;
  final ValidateSeatLimit validateSeatLimit;
  final AnalyticsService analyticsService;

  String? _libraryId;
  String? _ownerId;

  /// Loads rooms, beds and active/reserved stays of the PG.
  Future<void> loadMemberships({
    required String libraryId,
    required String ownerId,
  }) async {
    _libraryId = libraryId;
    _ownerId = ownerId;
    emit(state.copyWith(status: MembershipAssignmentStatus.loading));

    final membershipResult = await membershipRepository
        .getActiveAndReservedMembershipsForLibrary(libraryId);
    final roomsResult = await roomRepository.getRoomsByLibrary(libraryId);
    final bedsResult = await roomRepository.getBedsByLibrary(libraryId);

    final failure =
        membershipResult.fold<Failure?>((f) => f, (_) => null) ??
        roomsResult.fold<Failure?>((f) => f, (_) => null) ??
        bedsResult.fold<Failure?>((f) => f, (_) => null);
    if (failure != null) {
      emit(
        state.copyWith(
          status: MembershipAssignmentStatus.error,
          failure: failure,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: MembershipAssignmentStatus.loaded,
        memberships: membershipResult.getOrElse(() => const []),
        rooms: roomsResult.getOrElse(() => const []),
        beds: bedsResult.getOrElse(() => const []),
      ),
    );
  }

  /// Selects a bed. The room is taken from the bed when it is known.
  void selectBed(String bedId, {String? roomId}) {
    emit(
      state.copyWith(
        selectedBedId: bedId,
        selectedRoomId: roomId,
        clearFailure: true,
      ),
    );
  }

  /// Clears the bed selection.
  void clearSelection() {
    emit(state.copyWith(clearSelectedBed: true));
  }

  /// Assigns a stay on the selected bed to a student.
  /// Supports partial payments, custom start date and custom duration.
  Future<void> assign({
    required String studentPhone,
    String? studentName,
    required DateTime expiryDate,
    required MembershipPlan plan,
    PaymentMode? paymentMethod,
    bool markCashReceived = false,
    PaymentBreakdown? paymentBreakdown,
    DateTime? startDate,
    int? customDurationDays,
    int? customDurationMonths,
    String? excludeMembershipId,
    DateTime? paymentReceivedDate,
  }) async {
    final bedId = state.selectedBedId;
    if (_libraryId == null || bedId == null || _ownerId == null) {
      return;
    }

    emit(
      state.copyWith(
        status: MembershipAssignmentStatus.submitting,
        clearFailure: true,
      ),
    );

    final seatLimitResult = await validateSeatLimit(
      ValidateSeatLimitParams(ownerId: _ownerId!),
    );
    if (seatLimitResult.isLeft()) {
      emit(
        state.copyWith(
          status: MembershipAssignmentStatus.error,
          failure: seatLimitResult.fold((f) => f, (_) => null),
        ),
      );
      return;
    }

    final membershipId = DateTime.now().millisecondsSinceEpoch.toString();

    final result = await assignMembershipToBed(
      AssignMembershipToBedParams(
        membershipId: membershipId,
        libraryId: _libraryId!,
        studentPhone: studentPhone,
        studentName: studentName,
        bedId: bedId,
        expiryDate: expiryDate,
        plan: plan,
        paymentMethod: paymentMethod,
        paymentBreakdown: paymentBreakdown,
        markCashReceived: markCashReceived,
        startDate: startDate,
        customDurationDays: customDurationDays,
        customDurationMonths: customDurationMonths,
        excludeMembershipId: excludeMembershipId,
        paymentReceivedDate: paymentReceivedDate,
      ),
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: MembershipAssignmentStatus.error,
          failure: failure,
        ),
      ),
      (membership) {
        _trackMembershipCreated(membership, plan);
        emit(
          state.copyWith(
            status: MembershipAssignmentStatus.success,
            memberships: [...state.memberships, membership],
            savedMembership: membership,
            clearSelectedBed: true,
          ),
        );
      },
    );
  }

  /// Moves an existing stay to another bed and/or changes its expiry date.
  Future<void> update({
    required String membershipId,
    String? newBedId,
    DateTime? newExpiryDate,
  }) async {
    emit(
      state.copyWith(
        status: MembershipAssignmentStatus.submitting,
        clearFailure: true,
      ),
    );

    final result = await updateMembership(
      UpdateMembershipParams(
        membershipId: membershipId,
        newBedId: newBedId,
        newExpiryDate: newExpiryDate,
      ),
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          status: MembershipAssignmentStatus.error,
          failure: failure,
        ),
      ),
      (membership) {
        final updatedList = state.memberships.map((m) {
          return m.id == membership.id ? membership : m;
        }).toList();

        emit(
          state.copyWith(
            status: MembershipAssignmentStatus.success,
            memberships: updatedList,
            savedMembership: membership,
          ),
        );
      },
    );
  }

  /// Resets to loaded state (for form reset).
  void resetForm() {
    emit(
      state.copyWith(
        status: MembershipAssignmentStatus.loaded,
        clearSelectedBed: true,
        clearFailure: true,
        clearSavedMembership: true,
      ),
    );
  }

  void _trackMembershipCreated(Membership membership, MembershipPlan plan) {
    final amount = membership.paymentBreakdown?.totalAmount ?? 0.0;

    analyticsService.trackMembershipCreated(
      membershipId: membership.id,
      planType: plan.name,
      duration: _calculateDuration(membership),
      amount: amount,
      additionalParams: {
        'bed_id': membership.bedId ?? 'none',
        'room_id': membership.roomId ?? 'none',
        'payment_method': membership.paymentMethod?.name ?? 'none',
        'is_partial_payment': membership.paymentBreakdown != null
            ? 'true'
            : 'false',
        'has_payment_breakdown': membership.paymentBreakdown != null
            ? 'true'
            : 'false',
      },
    );
  }

  String _calculateDuration(Membership membership) {
    final duration = membership.endDate.difference(membership.startDate).inDays;
    return '${duration}d';
  }
}

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/membership.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/membership_failures.dart';
import '../failures/bed_failures.dart';
import '../repositories/invoice_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';

/// Use case for updating a stay (bed, dates or student name).
/// Moving to another bed checks that the bed is free and takes that bed's
/// room, label and rent. Associated invoices are updated when dates or the
/// bed change.
class UpdateMembership implements UseCase<Membership, UpdateMembershipParams> {
  const UpdateMembership({
    required this.membershipRepository,
    required this.invoiceRepository,
    required this.roomRepository,
  });

  final MembershipRepository membershipRepository;
  final InvoiceRepository invoiceRepository;
  final RoomRepository roomRepository;

  @override
  Future<Either<Failure, Membership>> call(
    UpdateMembershipParams params,
  ) async {
    // Validate input
    final validationError = _validate(params);
    if (validationError != null) {
      return Left(validationError);
    }

    // Get existing membership
    final existingResult = await membershipRepository.getMembershipById(
      params.membershipId,
    );

    return existingResult.fold((failure) => Left(failure), (existing) async {
      if (!existing.isEditable) {
        return Left(
          MembershipNotActiveFailure(
            message: _notEditableMessage(existing.status),
          ),
        );
      }

      // Moving to another bed: the bed must be free, and the stay takes the
      // bed's room, label and rent.
      final bedChanged =
          params.newBedId != null && params.newBedId != existing.bedId;
      PgBed? newBed;
      PgRoom? newRoom;
      if (bedChanged) {
        final bedsResult = await roomRepository.getBedsByLibrary(
          existing.libraryId,
        );
        final roomsResult = await roomRepository.getRoomsByLibrary(
          existing.libraryId,
        );
        final beds = bedsResult.fold<List<PgBed>?>((_) => null, (b) => b);
        final rooms = roomsResult.fold<List<PgRoom>?>((_) => null, (r) => r);
        if (beds == null) {
          return bedsResult.fold(
            (f) => Left(f),
            (_) => const Left(BedNotFoundFailure()),
          );
        }
        if (rooms == null) {
          return roomsResult.fold(
            (f) => Left(f),
            (_) => const Left(BedNotFoundFailure()),
          );
        }
        newBed = beds.where((b) => b.id == params.newBedId).firstOrNull;
        if (newBed == null || !newBed.isActive) {
          return const Left(BedNotFoundFailure());
        }
        newRoom = rooms.where((r) => r.id == newBed!.roomId).firstOrNull;
        if (newRoom == null) {
          return const Left(BedNotFoundFailure(message: 'Room not found'));
        }

        final occupantsResult = await membershipRepository
            .getMembershipsByBedId(
              libraryId: existing.libraryId,
              bedId: newBed.id,
            );
        final occupants = occupantsResult.fold<List<Membership>?>(
          (_) => null,
          (m) => m,
        );
        if (occupants == null) {
          return occupantsResult.fold(
            (f) => Left(f),
            (_) => const Left(BedNotFoundFailure()),
          );
        }
        if (occupants.any((m) => m.id != existing.id)) {
          return const Left(
            BedAlreadyOccupiedFailure(
              message: 'Bed is already occupied by another tenant',
            ),
          );
        }
      }

      // Validate dates if both are being updated
      final newStartDate = params.newStartDate ?? existing.startDate;
      final newEndDate = params.newExpiryDate ?? existing.endDate;

      if (newEndDate.isBefore(newStartDate)) {
        return const Left(
          InvalidExpiryDateFailure(
            message: 'End date must be after start date',
          ),
        );
      }

      // Update membership
      final newBedLabel = newBed == null
          ? existing.bedLabel
          : '${newRoom!.roomNumber} · Bed ${newBed.bedNumber}';

      final updated = existing.copyWith(
        studentName: params.newStudentName ?? existing.studentName,
        startDate: newStartDate,
        endDate: newEndDate,
        roomId: newRoom?.id ?? existing.roomId,
        bedId: newBed?.id ?? existing.bedId,
        bedLabel: newBedLabel,
        monthlyRent: newBed?.monthlyRent ?? existing.monthlyRent,
      );

      final updateResult = await membershipRepository.updateMembership(updated);

      // Update associated invoices if dates or seat changed
      final datesChanged =
          newEndDate != existing.endDate || newStartDate != existing.startDate;

      if ((datesChanged || bedChanged) && updateResult.isRight()) {
        // Update invoices asynchronously (don't block on failures)
        _updateAssociatedInvoices(
          membershipId: existing.id,
          newEndDate: newEndDate,
          newBedLabel: newBedLabel,
        ).catchError((_) {
          // Silently handle errors - invoice update is not critical
        });
      }

      return updateResult;
    });
  }

  /// Updates all invoices of a membership when its dates or bed change.
  Future<void> _updateAssociatedInvoices({
    required String membershipId,
    required DateTime newEndDate,
    required String? newBedLabel,
  }) async {
    final invoicesResult = await invoiceRepository.getInvoicesByMembershipIds([
      membershipId,
    ]);

    return invoicesResult.fold(
      (_) async {
        // Silently fail - invoice update is not critical for membership update
      },
      (invoices) async {
        for (final invoice in invoices) {
          final updatedInvoice = invoice.copyWith(
            expiryDate: newEndDate,
            bedLabel: newBedLabel ?? invoice.bedLabel,
          );
          // Failures are logged but don't block the membership update
          await invoiceRepository.updateInvoice(updatedInvoice);
        }
      },
    );
  }

  /// Builds a user-facing message describing why the membership can't be
  /// edited. Speaks in terms the owner understands rather than the generic
  /// "inactive" label, which previously confused owners trying to edit
  /// memberships still awaiting payment approval.
  String _notEditableMessage(MembershipStatus status) {
    switch (status) {
      case MembershipStatus.expired:
        return 'Cannot edit an expired membership. Renew it instead.';
      case MembershipStatus.cancelled:
        return 'Cannot edit a cancelled membership.';
      case MembershipStatus.suspended:
        return 'Cannot edit a suspended membership.';
      case MembershipStatus.active:
      case MembershipStatus.pendingPayment:
      case MembershipStatus.pendingApproval:
        // Defensive: editable states should never reach this branch.
        return 'Cannot edit this membership.';
    }
  }

  Failure? _validate(UpdateMembershipParams params) {
    if (params.membershipId.trim().isEmpty) {
      return const InvalidMembershipDataFailure(
        message: 'Membership ID is required',
      );
    }
    if (params.newStartDate != null &&
        params.newStartDate!.isBefore(DateTime(2020))) {
      return const InvalidMembershipDataFailure(
        message: 'Start date must be valid',
      );
    }
    if (params.newExpiryDate != null &&
        params.newStartDate != null &&
        params.newExpiryDate!.isBefore(params.newStartDate!)) {
      return const InvalidExpiryDateFailure(
        message: 'End date must be after start date',
      );
    }
    return null;
  }
}

/// Parameters for UpdateMembership use case.
class UpdateMembershipParams extends Equatable {
  const UpdateMembershipParams({
    required this.membershipId,
    this.newBedId,
    this.newStartDate,
    this.newExpiryDate,
    this.newStudentName,
  });

  final String membershipId;
  final String? newBedId;
  final DateTime? newStartDate;
  final DateTime? newExpiryDate;
  final String? newStudentName;

  @override
  List<Object?> get props => [
    membershipId,
    newBedId,
    newStartDate,
    newExpiryDate,
    newStudentName,
  ];
}

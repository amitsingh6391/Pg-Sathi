import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../../core/services/analytics_service.dart';
import '../../data/services/membership_notification_service.dart';
import '../core/core.dart';
import '../entities/membership.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/bed_failures.dart';
import '../failures/membership_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';

/// Moves an active stay to a different bed.
///
/// The new bed must be free. The stay takes the new bed's room, label and
/// monthly rent.
class ReassignBed implements UseCase<Membership, ReassignBedParams> {
  const ReassignBed({
    required this.membershipRepository,
    required this.roomRepository,
    required this.libraryRepository,
    required this.analyticsService,
    this.notificationService,
  });

  final MembershipRepository membershipRepository;
  final RoomRepository roomRepository;
  final LibraryRepository libraryRepository;
  final AnalyticsService analyticsService;
  final MembershipNotificationService? notificationService;

  @override
  Future<Either<Failure, Membership>> call(ReassignBedParams params) async {
    if (params.membershipId.trim().isEmpty) {
      return const Left(
        InvalidMembershipDataFailure(message: 'Membership ID is required'),
      );
    }
    if (params.newBedId.trim().isEmpty) {
      return const Left(
        InvalidMembershipDataFailure(message: 'New bed must be selected'),
      );
    }

    final existingResult = await membershipRepository.getMembershipById(
      params.membershipId,
    );
    final existing = existingResult.fold<Membership?>((_) => null, (m) => m);
    if (existing == null) return existingResult;

    if (existing.status != MembershipStatus.active) {
      return const Left(
        MembershipNotActiveFailure(
          message: 'Cannot reassign an inactive membership',
        ),
      );
    }
    if (existing.bedId == params.newBedId) {
      return Right(existing);
    }

    // Find the new bed and its room.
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
    final newBed = beds.where((b) => b.id == params.newBedId).firstOrNull;
    if (newBed == null || !newBed.isActive) {
      return const Left(BedNotFoundFailure());
    }
    final newRoom = rooms.where((r) => r.id == newBed.roomId).firstOrNull;
    if (newRoom == null) {
      return const Left(BedNotFoundFailure(message: 'Room not found'));
    }

    // The bed must not hold another active or reserved stay.
    final occupantsResult = await membershipRepository.getMembershipsByBedId(
      libraryId: existing.libraryId,
      bedId: params.newBedId,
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

    final oldBedLabel = existing.bedLabel;
    final newBedLabel = bedLabelFor(newRoom.roomNumber, newBed.bedNumber);

    final updated = existing.copyWith(
      roomId: newRoom.id,
      bedId: newBed.id,
      bedLabel: newBedLabel,
      monthlyRent: newBed.monthlyRent,
    );
    final updateResult = await membershipRepository.updateMembership(updated);

    if (updateResult.isRight()) {
      if (updated.userId != null) {
        if (oldBedLabel != null) {
          await analyticsService.trackBedUnassigned(
            bedLabel: oldBedLabel,
            studentId: updated.userId!,
          );
        }
        await analyticsService.trackBedAssigned(
          bedLabel: newBedLabel,
          studentId: updated.userId!,
        );
      }
      if (notificationService != null && updated.userId != null) {
        _notifyStudent(updated, oldBedLabel, newBedLabel);
      }
    }
    return updateResult;
  }

  /// Fire-and-forget: failures are ignored.
  void _notifyStudent(
    Membership membership,
    String? oldBedLabel,
    String newBedLabel,
  ) {
    () async {
      try {
        final libraryResult = await libraryRepository.getLibraryById(
          membership.libraryId,
        );
        final library = libraryResult.fold((_) => null, (lib) => lib);
        if (library == null) return;
        await notificationService?.notifyStudentBedChanged(
          studentId: membership.userId!,
          libraryName: library.name,
          oldBedLabel: oldBedLabel ?? 'Unknown',
          newBedLabel: newBedLabel,
          membershipId: membership.id,
        );
      } catch (_) {
        // Non-critical.
      }
    }();
  }
}

/// Parameters for [ReassignBed].
class ReassignBedParams extends Equatable {
  const ReassignBedParams({required this.membershipId, required this.newBedId});

  final String membershipId;
  final String newBedId;

  @override
  List<Object?> get props => [membershipId, newBedId];
}

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/library_stats.dart';
import '../entities/membership.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';

/// Use case for getting library statistics for the dashboard.
///
/// - Total beds: number of active beds across all rooms of the PG.
/// - Occupied beds: beds with a stay that is active today.
/// - Reserved beds: beds with a pending-payment stay and no active stay.
///
/// Occupancy is keyed by bedId, so several membership documents on the same
/// bed (for example a renewal queued early) count as one bed.
class GetLibraryStats implements UseCase<LibraryStats, GetLibraryStatsParams> {
  const GetLibraryStats({
    required this.membershipRepository,
    required this.roomRepository,
  });

  final MembershipRepository membershipRepository;
  final RoomRepository roomRepository;

  @override
  Future<Either<Failure, LibraryStats>> call(
    GetLibraryStatsParams params,
  ) async {
    if (params.libraryId.trim().isEmpty) {
      return const Right(LibraryStats.empty());
    }

    final bedsResult = await roomRepository.getBedsByLibrary(params.libraryId);

    return bedsResult.fold((failure) => Left(failure), (beds) async {
      final totalBeds = beds.where((b) => b.isActive).length;

      final membershipsResult = await membershipRepository
          .getActiveAndReservedMembershipsForLibrary(params.libraryId);

      return membershipsResult.fold((failure) => Left(failure), (memberships) {
        final now = DateTime.now();
        final bedGroups = <String, List<Membership>>{};

        for (final m in memberships) {
          final bedId = m.bedId;
          if (bedId == null || bedId.isEmpty) continue;
          bedGroups.putIfAbsent(bedId, () => []).add(m);
        }

        var occupied = 0;
        var reserved = 0;

        for (final group in bedGroups.values) {
          // isActive checks status == active and startDate <= now <= endDate,
          // so future-dated advance bookings do not inflate the occupied count.
          final hasActiveStay = group.any((m) => m.isActive(now));
          final hasPendingStay = group.any(
            (m) => m.status == MembershipStatus.pendingPayment,
          );

          if (hasActiveStay) {
            occupied++;
          } else if (hasPendingStay) {
            reserved++;
          }
        }

        return Right(
          LibraryStats(
            totalSeats: totalBeds,
            occupiedSeats: occupied,
            reservedSeats: reserved,
          ),
        );
      });
    });
  }
}

/// Parameters for GetLibraryStats use case.
class GetLibraryStatsParams extends Equatable {
  const GetLibraryStatsParams({required this.libraryId});

  final String libraryId;

  @override
  List<Object?> get props => [libraryId];
}

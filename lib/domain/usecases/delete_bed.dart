import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/membership.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/bed_failures.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';
import 'room_edit_support.dart';

/// Deletes one vacant bed. The room keeps its other beds. The last bed of a
/// room cannot be deleted on its own; delete the room instead.
class DeleteBed implements UseCase<void, DeleteBedParams> {
  const DeleteBed({
    required this.roomRepository,
    required this.membershipRepository,
    required this.libraryRepository,
  });

  final RoomRepository roomRepository;
  final MembershipRepository membershipRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, void>> call(DeleteBedParams params) async {
    final bedsResult = await roomRepository.getBedsByLibrary(params.libraryId);
    final roomsResult = await roomRepository.getRoomsByLibrary(
      params.libraryId,
    );
    final failure =
        bedsResult.fold<Failure?>((failure) => failure, (_) => null) ??
        roomsResult.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) return Left(failure);

    final beds = bedsResult.getOrElse(() => const <PgBed>[]);
    final rooms = roomsResult.getOrElse(() => const <PgRoom>[]);
    final bed = beds.where((b) => b.id == params.bedId).firstOrNull;
    if (bed == null) return const Left(BedNotFoundFailure());
    final room = rooms.where((r) => r.id == bed.roomId).firstOrNull;
    if (room == null) return const Left(RoomNotFoundFailure());

    final roomBeds = beds.where((b) => b.roomId == room.id).toList();
    if (roomBeds.length <= 1) {
      return const Left(
        InvalidRoomSetupFailure(
          message: 'This is the last bed of the room. Delete the room instead.',
        ),
      );
    }

    final holdersResult = await bedHoldersByBedId(
      membershipRepository,
      params.libraryId,
    );
    final holders = holdersResult.fold<Map<String, MembershipStatus>?>(
      (_) => null,
      (h) => h,
    );
    if (holders == null) {
      return holdersResult.fold(
        (failure) => Left(failure),
        (_) => const Left(BedNotFoundFailure()),
      );
    }
    if (holders.containsKey(bed.id)) {
      return Left(
        RoomInUseFailure.forBed(
          'Room ${room.roomNumber} · Bed ${bed.bedNumber}',
        ),
      );
    }

    final saved = await roomRepository.saveRoomChanges(
      libraryId: params.libraryId,
      rooms: [
        room.copyWith(bedCount: roomBeds.length - 1, updatedAt: DateTime.now()),
      ],
      deletedBedIds: [bed.id],
    );
    if (saved.isLeft()) return saved;

    await syncLibraryBedCount(
      roomRepository: roomRepository,
      libraryRepository: libraryRepository,
      libraryId: params.libraryId,
    );
    return const Right(null);
  }
}

class DeleteBedParams extends Equatable {
  const DeleteBedParams({required this.libraryId, required this.bedId});

  final String libraryId;
  final String bedId;

  @override
  List<Object?> get props => [libraryId, bedId];
}

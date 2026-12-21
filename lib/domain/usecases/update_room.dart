import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/membership.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';
import '../room_setup/room_number_parser.dart';
import '../room_setup/room_sharing.dart';
import 'room_edit_support.dart';

/// Changes a room's number, sharing type, or rent per bed.
///
/// Growing the room adds beds. Shrinking it removes the highest-numbered beds,
/// which must be vacant. Rent applies to every bed of the room; stays already
/// billed keep their own rent.
class UpdateRoom implements UseCase<void, UpdateRoomParams> {
  const UpdateRoom({
    required this.roomRepository,
    required this.membershipRepository,
    required this.libraryRepository,
  });

  final RoomRepository roomRepository;
  final MembershipRepository membershipRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, void>> call(UpdateRoomParams params) async {
    if (params.rentPerBed <= 0) {
      return const Left(
        InvalidRoomSetupFailure(message: 'Enter a rent greater than zero'),
      );
    }

    final loaded = await loadRoomWithBeds(
      roomRepository,
      params.libraryId,
      params.roomId,
    );
    final current = loaded.fold<RoomWithBeds?>((_) => null, (r) => r);
    if (current == null) {
      return loaded.fold(
        (failure) => Left(failure),
        (_) => const Left(RoomNotFoundFailure()),
      );
    }
    final room = current.room;

    final number = RoomNumberParser.normalize(params.roomNumber);
    final clash = current.allRooms.any(
      (other) =>
          other.id != room.id &&
          RoomNumberParser.normalize(other.roomNumber) == number,
    );
    if (clash) {
      return Left(DuplicateRoomNumbersFailure(roomNumbers: [number]));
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
        (_) => const Left(RoomNotFoundFailure()),
      );
    }

    final target = params.sharing.bedsPerRoom;
    final keep = current.beds.take(target).toList();
    final removed = current.beds.skip(target).toList();
    for (final bed in removed) {
      if (holders.containsKey(bed.id)) {
        return Left(
          RoomInUseFailure.forBed(
            'Room ${room.roomNumber} · Bed ${bed.bedNumber}',
          ),
        );
      }
    }

    final now = DateTime.now();
    final added = [
      for (var i = 0; i < target - keep.length; i++)
        PgBed(
          id: roomRepository.generateId(),
          pgPropertyId: params.libraryId,
          roomId: room.id,
          bedNumber: '${nextBedNumber(current.beds) + i}',
          monthlyRent: params.rentPerBed,
          occupancyStatus: PgBedOccupancy.vacant,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        ),
    ];
    final changedBeds = [
      for (final bed in keep)
        bed.copyWith(monthlyRent: params.rentPerBed, updatedAt: now),
      ...added,
    ];

    // Built directly (not copyWith) so a custom sharing name can be cleared.
    final updatedRoom = PgRoom(
      id: room.id,
      pgPropertyId: room.pgPropertyId,
      roomNumber: number,
      bedCount: target,
      floor: room.floor,
      roomType: params.sharing.type.roomType,
      customSharingName: params.sharing.isCustom ? params.sharing.label : null,
      monthlyRentPerBed: params.rentPerBed,
      isActive: room.isActive,
      createdAt: room.createdAt,
      updatedAt: now,
    );

    final saved = await roomRepository.saveRoomChanges(
      libraryId: params.libraryId,
      rooms: [updatedRoom],
      beds: changedBeds,
      deletedBedIds: [for (final bed in removed) bed.id],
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

class UpdateRoomParams extends Equatable {
  const UpdateRoomParams({
    required this.libraryId,
    required this.roomId,
    required this.roomNumber,
    required this.sharing,
    required this.rentPerBed,
  });

  final String libraryId;
  final String roomId;
  final String roomNumber;
  final RoomSharing sharing;
  final double rentPerBed;

  @override
  List<Object?> get props => [
    libraryId,
    roomId,
    roomNumber,
    sharing,
    rentPerBed,
  ];
}

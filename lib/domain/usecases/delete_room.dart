import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/membership.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';
import 'room_edit_support.dart';

/// Deletes a room and all of its beds. Refused while any bed of the room has a
/// tenant or a reserved stay. Past stays keep their stored bed label.
class DeleteRoom implements UseCase<void, DeleteRoomParams> {
  const DeleteRoom({
    required this.roomRepository,
    required this.membershipRepository,
    required this.libraryRepository,
  });

  final RoomRepository roomRepository;
  final MembershipRepository membershipRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, void>> call(DeleteRoomParams params) async {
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

    for (final bed in current.beds) {
      if (holders.containsKey(bed.id)) {
        return Left(
          RoomInUseFailure.forBed(
            'Room ${current.room.roomNumber} · Bed ${bed.bedNumber}',
          ),
        );
      }
    }

    final saved = await roomRepository.saveRoomChanges(
      libraryId: params.libraryId,
      deletedRoomIds: [current.room.id],
      deletedBedIds: [for (final bed in current.beds) bed.id],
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

class DeleteRoomParams extends Equatable {
  const DeleteRoomParams({required this.libraryId, required this.roomId});

  final String libraryId;
  final String roomId;

  @override
  List<Object?> get props => [libraryId, roomId];
}

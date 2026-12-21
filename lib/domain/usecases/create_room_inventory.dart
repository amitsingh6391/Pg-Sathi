import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/pg_room.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/room_repository.dart';
import '../room_setup/room_group.dart';
import '../room_setup/room_inventory_planner.dart';
import '../room_setup/room_number_parser.dart';
import 'room_edit_support.dart';

/// Creates individual rooms and beds for the given room groups.
///
/// Re-checks duplicates against the database right before writing, because
/// the screen's check may be stale. After a successful write the library's
/// cached bed count (`Library.capacity`) is refreshed from the bed records.
class CreateRoomInventory
    implements UseCase<RoomSetupResult, CreateRoomInventoryParams> {
  const CreateRoomInventory({
    required this.roomRepository,
    required this.libraryRepository,
  });

  final RoomRepository roomRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, RoomSetupResult>> call(
    CreateRoomInventoryParams params,
  ) async {
    if (params.groups.isEmpty) {
      return const Left(InvalidRoomSetupFailure());
    }

    final existing = await roomRepository.getRoomsByLibrary(params.libraryId);
    Failure? loadFailure;
    final rooms = existing.fold<List<PgRoom>>((failure) {
      loadFailure = failure;
      return const [];
    }, (loaded) => loaded);
    if (loadFailure != null) return Left(loadFailure!);
    final takenNumbers = {
      for (final room in rooms) RoomNumberParser.normalize(room.roomNumber),
    };

    final requested = [
      for (final group in params.groups)
        for (final number in group.roomNumbers)
          RoomNumberParser.normalize(number),
    ];

    final clashes = requested.where(takenNumbers.contains).toSet().toList();
    if (clashes.isNotEmpty) {
      return Left(DuplicateRoomNumbersFailure(roomNumbers: clashes));
    }

    final repeated = <String>{};
    final seen = <String>{};
    for (final number in requested) {
      if (!seen.add(number)) repeated.add(number);
    }
    if (repeated.isNotEmpty) {
      return Left(DuplicateRoomNumbersFailure(roomNumbers: repeated.toList()));
    }

    final inventory = RoomInventoryPlanner.build(
      groups: params.groups,
      libraryId: params.libraryId,
      newId: roomRepository.generateId,
      now: DateTime.now(),
    );
    final batches = RoomInventoryPlanner.toBatches(inventory);

    final commit = await roomRepository.commitRoomInventory(
      libraryId: params.libraryId,
      batches: batches,
    );
    final failure = commit.fold<Failure?>((failure) => failure, (_) => null);
    if (failure != null) return Left(failure);

    await syncLibraryBedCount(
      roomRepository: roomRepository,
      libraryRepository: libraryRepository,
      libraryId: params.libraryId,
    );

    return Right(
      RoomSetupResult(
        roomCount: inventory.length,
        bedCount: inventory.fold(0, (sum, item) => sum + item.beds.length),
      ),
    );
  }
}

class CreateRoomInventoryParams extends Equatable {
  const CreateRoomInventoryParams({
    required this.libraryId,
    required this.groups,
  });

  final String libraryId;
  final List<RoomGroup> groups;

  @override
  List<Object?> get props => [libraryId, groups];
}

/// Counts reported after a successful setup.
class RoomSetupResult extends Equatable {
  const RoomSetupResult({required this.roomCount, required this.bedCount});

  final int roomCount;
  final int bedCount;

  @override
  List<Object?> get props => [roomCount, bedCount];
}

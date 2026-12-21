import 'package:dartz/dartz.dart';

import '../core/failure.dart';
import '../entities/membership.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';
import '../repositories/room_repository.dart';

/// A room with its beds and every other room of the PG (for duplicate checks).
class RoomWithBeds {
  const RoomWithBeds({
    required this.room,
    required this.beds,
    required this.allRooms,
  });

  final PgRoom room;

  /// Beds of [room], ordered by bed number.
  final List<PgBed> beds;
  final List<PgRoom> allRooms;
}

/// Loads [roomId] with its beds. Fails with [RoomNotFoundFailure] if the room
/// is not in the PG.
Future<Either<Failure, RoomWithBeds>> loadRoomWithBeds(
  RoomRepository roomRepository,
  String libraryId,
  String roomId,
) async {
  final roomsResult = await roomRepository.getRoomsByLibrary(libraryId);
  final bedsResult = await roomRepository.getBedsByLibrary(libraryId);

  final failure =
      roomsResult.fold<Failure?>((failure) => failure, (_) => null) ??
      bedsResult.fold<Failure?>((failure) => failure, (_) => null);
  if (failure != null) return Left(failure);

  final rooms = roomsResult.getOrElse(() => const <PgRoom>[]);
  final beds = bedsResult.getOrElse(() => const <PgBed>[]);
  final room = rooms.where((r) => r.id == roomId).firstOrNull;
  if (room == null) return const Left(RoomNotFoundFailure());

  final roomBeds = beds.where((b) => b.roomId == roomId).toList()
    ..sort(compareBedNumbers);
  return Right(RoomWithBeds(room: room, beds: roomBeds, allRooms: rooms));
}

/// Orders bed numbers numerically when both are numbers, otherwise by text.
int compareBedNumbers(PgBed a, PgBed b) {
  final x = int.tryParse(a.bedNumber);
  final y = int.tryParse(b.bedNumber);
  if (x != null && y != null) return x.compareTo(y);
  return a.bedNumber.compareTo(b.bedNumber);
}

/// The next free bed number after [beds], e.g. 4 after beds 1 to 3.
int nextBedNumber(Iterable<PgBed> beds) {
  var highest = 0;
  for (final bed in beds) {
    final n = int.tryParse(bed.bedNumber) ?? 0;
    if (n > highest) highest = n;
  }
  return highest + 1;
}

/// Which beds a stay holds right now, keyed by bed id. An active stay wins
/// over a reserved (pending payment) one.
Future<Either<Failure, Map<String, MembershipStatus>>> bedHoldersByBedId(
  MembershipRepository membershipRepository,
  String libraryId,
) async {
  final result = await membershipRepository
      .getActiveAndReservedMembershipsForLibrary(libraryId);
  return result.map((memberships) {
    final holders = <String, MembershipStatus>{};
    for (final m in memberships) {
      final bedId = m.bedId;
      if (bedId == null) continue;
      if (m.status != MembershipStatus.active &&
          m.status != MembershipStatus.pendingPayment) {
        continue;
      }
      final current = holders[bedId];
      if (current == null || m.status == MembershipStatus.active) {
        holders[bedId] = m.status;
      }
    }
    return holders;
  });
}

/// Recomputes the PG's cached bed count (`Library.capacity`) from its active
/// beds. Best effort: the room change is already saved, so a failure here only
/// leaves the cached count stale until the next change.
Future<void> syncLibraryBedCount({
  required RoomRepository roomRepository,
  required LibraryRepository libraryRepository,
  required String libraryId,
}) async {
  final bedsResult = await roomRepository.getBedsByLibrary(libraryId);
  final libraryResult = await libraryRepository.getLibraryById(libraryId);

  final beds = bedsResult.getOrElse(() => const []);
  final library = libraryResult.getOrElse(() => null);
  if (library == null) return;

  final activeBeds = beds.where((bed) => bed.isActive).length;
  if (activeBeds == library.capacity) return;

  await libraryRepository.updateLibrary(library.copyWith(capacity: activeBeds));
}

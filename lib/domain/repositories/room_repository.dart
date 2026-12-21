import 'package:dartz/dartz.dart';

import '../core/failure.dart';
import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../entities/pg_room_inventory.dart';

/// Rooms and beds of a PG. Stored under libraries/{libraryId}/rooms and
/// libraries/{libraryId}/beds.
abstract class RoomRepository {
  /// Returns a new unique id for a room or bed document.
  String generateId();

  Future<Either<Failure, List<PgRoom>>> getRoomsByLibrary(String libraryId);

  /// All beds of a PG, across every room.
  Future<Either<Failure, List<PgBed>>> getBedsByLibrary(String libraryId);

  /// Applies edits to existing rooms and beds, and deletes the given ones, in a
  /// single atomic batch. Used by edit and delete of rooms and beds.
  Future<Either<Failure, void>> saveRoomChanges({
    required String libraryId,
    List<PgRoom> rooms = const [],
    List<PgBed> beds = const [],
    List<String> deletedRoomIds = const [],
    List<String> deletedBedIds = const [],
  });

  /// Writes the inventory batch by batch. Each batch is atomic. If any batch
  /// fails, everything this call attempted is removed again.
  Future<Either<Failure, void>> commitRoomInventory({
    required String libraryId,
    required List<List<PgRoomInventory>> batches,
  });
}

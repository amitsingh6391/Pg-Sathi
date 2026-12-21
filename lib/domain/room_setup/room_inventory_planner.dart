import '../entities/pg_bed.dart';
import '../entities/pg_room.dart';
import '../entities/pg_room_inventory.dart';
import 'room_group.dart';
import 'room_number_parser.dart';
import 'room_sharing.dart';

/// Expands room groups into individual rooms and beds, and splits them into
/// write batches. Pure logic: ids are supplied by the caller.
class RoomInventoryPlanner {
  const RoomInventoryPlanner._();

  /// Firestore allows 500 writes per batch. Stay well below it.
  static const int maxWritesPerBatch = 400;

  static List<PgRoomInventory> build({
    required List<RoomGroup> groups,
    required String libraryId,
    required String Function() newId,
    required DateTime now,
  }) {
    final inventory = <PgRoomInventory>[];
    for (final group in groups) {
      for (final number in group.roomNumbers) {
        final roomId = newId();
        final roomType = group.sharing.type.roomType;
        final room = PgRoom(
          id: roomId,
          pgPropertyId: libraryId,
          roomNumber: RoomNumberParser.normalize(number),
          bedCount: group.sharing.bedsPerRoom,
          roomType: roomType,
          customSharingName: group.sharing.isCustom
              ? group.sharing.label
              : null,
          monthlyRentPerBed: group.rentPerBed,
          isActive: true,
          createdAt: now,
          updatedAt: now,
        );
        final beds = [
          for (var i = 1; i <= group.sharing.bedsPerRoom; i++)
            PgBed(
              id: newId(),
              pgPropertyId: libraryId,
              roomId: roomId,
              bedNumber: '$i',
              monthlyRent: group.rentPerBed,
              occupancyStatus: PgBedOccupancy.vacant,
              isActive: true,
              createdAt: now,
              updatedAt: now,
            ),
        ];
        inventory.add(PgRoomInventory(room: room, beds: beds));
      }
    }
    return inventory;
  }

  /// Splits inventory into batches of whole rooms. A room and its beds are
  /// never split across batches.
  static List<List<PgRoomInventory>> toBatches(
    List<PgRoomInventory> inventory, {
    int maxWrites = maxWritesPerBatch,
  }) {
    final batches = <List<PgRoomInventory>>[];
    var current = <PgRoomInventory>[];
    var currentWrites = 0;

    for (final item in inventory) {
      if (item.writeCount > maxWrites) {
        throw ArgumentError.value(
          item.room.roomNumber,
          'inventory',
          'A single room needs ${item.writeCount} writes, more than $maxWrites',
        );
      }
      if (currentWrites + item.writeCount > maxWrites) {
        batches.add(current);
        current = <PgRoomInventory>[];
        currentWrites = 0;
      }
      current.add(item);
      currentWrites += item.writeCount;
    }
    if (current.isNotEmpty) batches.add(current);
    return batches;
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_room_inventory.dart';
import 'package:pg_manager/domain/room_setup/room_group.dart';
import 'package:pg_manager/domain/room_setup/room_inventory_planner.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';

void main() {
  var counter = 0;
  String nextId() => 'id${counter++}';
  final now = DateTime(2026, 12, 12);

  setUp(() => counter = 0);

  group('RoomInventoryPlanner.build', () {
    test('creates one room per number and one bed per bed count', () {
      final inventory = RoomInventoryPlanner.build(
        groups: [
          RoomGroup(
            id: 'g1',
            roomNumbers: const ['101', '105'],
            sharing: RoomSharing.standard(RoomSharingType.double),
            rentPerBed: 8000,
          ),
        ],
        libraryId: 'lib1',
        newId: nextId,
        now: now,
      );

      expect(inventory, hasLength(2));
      expect(inventory.map((i) => i.room.roomNumber), ['101', '105']);
      for (final item in inventory) {
        expect(item.room.pgPropertyId, 'lib1');
        expect(item.room.roomType, PgRoomType.double);
        expect(item.room.bedCount, 2);
        expect(item.beds, hasLength(2));
        expect(item.beds.map((b) => b.bedNumber), ['1', '2']);
        for (final bed in item.beds) {
          expect(bed.roomId, item.room.id);
          expect(bed.monthlyRent, 8000);
          expect(bed.occupancyStatus, PgBedOccupancy.vacant);
        }
      }
    });

    test('custom sharing stores the name and the numeric bed count', () {
      final inventory = RoomInventoryPlanner.build(
        groups: [
          RoomGroup(
            id: 'g2',
            roomNumbers: const ['106'],
            sharing: const RoomSharing(
              type: RoomSharingType.custom,
              bedsPerRoom: 5,
              customName: 'Five Sharing',
            ),
            rentPerBed: 6000,
          ),
        ],
        libraryId: 'lib1',
        newId: nextId,
        now: now,
      );

      final room = inventory.single.room;
      expect(room.roomType, PgRoomType.custom);
      expect(room.customSharingName, 'Five Sharing');
      expect(room.sharingLabel, 'Five Sharing');
      expect(room.bedCount, 5);
      expect(inventory.single.beds, hasLength(5));
    });

    test('every id is unique', () {
      final inventory = RoomInventoryPlanner.build(
        groups: [
          RoomGroup(
            id: 'g1',
            roomNumbers: const ['101', '102', '103'],
            sharing: RoomSharing.standard(RoomSharingType.triple),
            rentPerBed: 7000,
          ),
        ],
        libraryId: 'lib1',
        newId: nextId,
        now: now,
      );
      final ids = [
        for (final item in inventory) ...[
          item.room.id,
          ...item.beds.map((b) => b.id),
        ],
      ];
      expect(ids.toSet(), hasLength(ids.length));
    });
  });

  group('RoomInventoryPlanner.toBatches', () {
    PgRoomInventory roomWithBeds(String number, int beds) {
      return PgRoomInventory(
        room: PgRoom(
          id: 'r$number',
          pgPropertyId: 'lib1',
          roomNumber: number,
          bedCount: beds,
        ),
        beds: [
          for (var i = 1; i <= beds; i++)
            PgBed(
              id: 'b$number-$i',
              pgPropertyId: 'lib1',
              roomId: 'r$number',
              bedNumber: '$i',
            ),
        ],
      );
    }

    test('keeps a room and its beds in the same batch', () {
      final inventory = [for (var i = 0; i < 10; i++) roomWithBeds('$i', 3)];
      // Each room is 4 writes. A limit of 10 fits two rooms per batch.
      final batches = RoomInventoryPlanner.toBatches(inventory, maxWrites: 10);

      expect(batches.every((b) => b.length <= 2), isTrue);
      expect(batches.expand((b) => b).length, 10);
      for (final batch in batches) {
        final writes = batch.fold<int>(0, (sum, i) => sum + i.writeCount);
        expect(writes, lessThanOrEqualTo(10));
      }
    });

    test('200 rooms with two beds each stay within the batch limit', () {
      final inventory = [for (var i = 0; i < 200; i++) roomWithBeds('$i', 2)];
      final batches = RoomInventoryPlanner.toBatches(inventory);

      expect(batches.length, greaterThan(1));
      for (final batch in batches) {
        final writes = batch.fold<int>(0, (sum, i) => sum + i.writeCount);
        expect(
          writes,
          lessThanOrEqualTo(RoomInventoryPlanner.maxWritesPerBatch),
        );
      }
      expect(batches.expand((b) => b).length, 200);
    });

    test('returns no batches for empty inventory', () {
      expect(RoomInventoryPlanner.toBatches(const []), isEmpty);
    });

    test('rejects a single room larger than one batch', () {
      expect(
        () => RoomInventoryPlanner.toBatches([
          roomWithBeds('1', 5),
        ], maxWrites: 3),
        throwsArgumentError,
      );
    });
  });
}

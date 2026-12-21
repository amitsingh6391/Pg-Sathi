import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pg_manager/data/repositories/room_repository_impl.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_room_inventory.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late RoomRepositoryImpl repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = RoomRepositoryImpl(
      firestore: firestore,
      retryDelay: Duration.zero,
    );
  });

  PgRoomInventory inventory(String id, String number, int beds) {
    return PgRoomInventory(
      room: PgRoom(
        id: id,
        pgPropertyId: 'lib1',
        roomNumber: number,
        bedCount: beds,
        roomType: PgRoomType.double,
        monthlyRentPerBed: 8000,
      ),
      beds: [
        for (var i = 1; i <= beds; i++)
          PgBed(
            id: '$id-b$i',
            pgPropertyId: 'lib1',
            roomId: id,
            bedNumber: '$i',
            monthlyRent: 8000,
          ),
      ],
    );
  }

  test('writes rooms and beds as documents under the library', () async {
    final result = await repository.commitRoomInventory(
      libraryId: 'lib1',
      batches: [
        [inventory('r1', '101', 2), inventory('r2', '105', 2)],
      ],
    );

    expect(result.isRight(), isTrue);
    final rooms = await firestore
        .collection('libraries')
        .doc('lib1')
        .collection('rooms')
        .get();
    final beds = await firestore
        .collection('libraries')
        .doc('lib1')
        .collection('beds')
        .get();

    expect(rooms.docs.length, 2);
    expect(beds.docs.length, 4);
    final bed = beds.docs.firstWhere((d) => d.id == 'r1-b1');
    expect(bed.data()['roomId'], 'r1');
    expect(bed.data()['occupancyStatus'], 'vacant');
    expect(bed.data()['monthlyRent'], 8000);
  });

  test('reads back rooms for a library', () async {
    await repository.commitRoomInventory(
      libraryId: 'lib1',
      batches: [
        [inventory('r1', '101', 2)],
      ],
    );
    await repository.commitRoomInventory(
      libraryId: 'lib2',
      batches: [
        [inventory('r9', '900', 1)],
      ],
    );

    final result = await repository.getRoomsByLibrary('lib1');
    final rooms = result.getOrElse(() => const <PgRoom>[]);
    expect(rooms.map((r) => r.roomNumber), ['101']);
    expect(rooms.single.roomType, PgRoomType.double);
    expect(rooms.single.bedCount, 2);
  });

  test('generated ids are unique', () {
    expect(repository.generateId(), isNot(repository.generateId()));
  });

  test('saveRoomChanges applies edits and deletes in one go', () async {
    await repository.commitRoomInventory(
      libraryId: 'lib1',
      batches: [
        [inventory('r1', '101', 2), inventory('r2', '102', 1)],
      ],
    );

    final result = await repository.saveRoomChanges(
      libraryId: 'lib1',
      rooms: [
        const PgRoom(
          id: 'r1',
          pgPropertyId: 'lib1',
          roomNumber: '111',
          bedCount: 1,
          roomType: PgRoomType.single,
        ),
      ],
      beds: const [],
      deletedRoomIds: const ['r2'],
      deletedBedIds: const ['r1-b2', 'r2-b1'],
    );

    expect(result.isRight(), isTrue);
    final rooms = await repository.getRoomsByLibrary('lib1');
    final beds = await repository.getBedsByLibrary('lib1');
    rooms.fold((_) => fail('rooms failed'), (list) {
      expect(list.map((r) => r.id), ['r1']);
      expect(list.single.roomNumber, '111');
    });
    beds.fold((_) => fail('beds failed'), (list) {
      expect(list.map((b) => b.id), ['r1-b1']);
    });
  });

  test('saveRoomChanges with nothing to write succeeds', () async {
    final result = await repository.saveRoomChanges(
      libraryId: 'lib1',
      rooms: const [],
      beds: const [],
      deletedRoomIds: const [],
      deletedBedIds: const [],
    );
    expect(result.isRight(), isTrue);
  });
}

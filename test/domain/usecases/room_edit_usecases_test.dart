import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/failures/room_setup_failures.dart';
import 'package:pg_manager/domain/repositories/library_repository.dart';
import 'package:pg_manager/domain/repositories/membership_repository.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';
import 'package:pg_manager/domain/usecases/delete_bed.dart';
import 'package:pg_manager/domain/usecases/delete_room.dart';
import 'package:pg_manager/domain/usecases/update_room.dart';

class _MockRooms extends Mock implements RoomRepository {}

class _MockMemberships extends Mock implements MembershipRepository {}

class _MockLibraries extends Mock implements LibraryRepository {}

const _libraryId = 'lib1';

/// Room 101 with two beds, bed 1 held by a tenant.
const _room101 = PgRoom(
  id: 'r101',
  pgPropertyId: _libraryId,
  roomNumber: '101',
  bedCount: 2,
  roomType: PgRoomType.double,
  monthlyRentPerBed: 5000,
);

const _room102 = PgRoom(
  id: 'r102',
  pgPropertyId: _libraryId,
  roomNumber: '102',
  bedCount: 1,
  roomType: PgRoomType.single,
);

const _bed1 = PgBed(
  id: 'b1',
  pgPropertyId: _libraryId,
  roomId: 'r101',
  bedNumber: '1',
  monthlyRent: 5000,
);

const _bed2 = PgBed(
  id: 'b2',
  pgPropertyId: _libraryId,
  roomId: 'r101',
  bedNumber: '2',
  monthlyRent: 5000,
);

const _bed102 = PgBed(
  id: 'b3',
  pgPropertyId: _libraryId,
  roomId: 'r102',
  bedNumber: '1',
  monthlyRent: 4000,
);

Membership _stayOn(String bedId) => Membership(
  id: 'm-$bedId',
  libraryId: _libraryId,
  plan: MembershipPlan.monthly,
  startDate: DateTime(2026, 1, 1),
  endDate: DateTime(2099, 1, 1),
  status: MembershipStatus.active,
  phoneNumber: '9999999999',
  bedId: bedId,
);

void main() {
  late _MockRooms rooms;
  late _MockMemberships memberships;
  late _MockLibraries libraries;

  setUpAll(() {
    registerFallbackValue(<PgRoom>[]);
    registerFallbackValue(<PgBed>[]);
    registerFallbackValue(<String>[]);
  });

  setUp(() {
    rooms = _MockRooms();
    memberships = _MockMemberships();
    libraries = _MockLibraries();

    when(() => rooms.getRoomsByLibrary(any())).thenAnswer(
      (_) async => const Right([_room101, _room102]),
    );
    when(() => rooms.getBedsByLibrary(any())).thenAnswer(
      (_) async => const Right([_bed1, _bed2, _bed102]),
    );
    when(() => memberships.getActiveAndReservedMembershipsForLibrary(any()))
        .thenAnswer((_) async => Right([_stayOn('b1')]));
    when(
      () => rooms.saveRoomChanges(
        libraryId: any(named: 'libraryId'),
        rooms: any(named: 'rooms'),
        beds: any(named: 'beds'),
        deletedRoomIds: any(named: 'deletedRoomIds'),
        deletedBedIds: any(named: 'deletedBedIds'),
      ),
    ).thenAnswer((_) async => const Right(null));
    var nextId = 0;
    when(() => rooms.generateId()).thenAnswer((_) => 'new-bed-${nextId++}');
    when(() => libraries.getLibraryById(any())).thenAnswer(
      (_) async => const Right(null),
    );
  });

  group('DeleteBed', () {
    DeleteBed build() => DeleteBed(
      roomRepository: rooms,
      membershipRepository: memberships,
      libraryRepository: libraries,
    );

    test('refuses a bed that has a tenant', () async {
      final result = await build()(
        const DeleteBedParams(libraryId: _libraryId, bedId: 'b1'),
      );

      expect(result.isLeft(), isTrue);
      result.fold(
        (failure) => expect(failure, isA<RoomInUseFailure>()),
        (_) => fail('expected a refusal'),
      );
      verifyNever(
        () => rooms.saveRoomChanges(
          libraryId: any(named: 'libraryId'),
          rooms: any(named: 'rooms'),
          beds: any(named: 'beds'),
          deletedRoomIds: any(named: 'deletedRoomIds'),
          deletedBedIds: any(named: 'deletedBedIds'),
        ),
      );
    });

    test('refuses the only bed of a room', () async {
      final result = await build()(
        const DeleteBedParams(libraryId: _libraryId, bedId: 'b3'),
      );

      result.fold(
        (failure) => expect(failure, isA<InvalidRoomSetupFailure>()),
        (_) => fail('expected a refusal'),
      );
    });

    test('removes a vacant bed and lowers the room bed count', () async {
      final result = await build()(
        const DeleteBedParams(libraryId: _libraryId, bedId: 'b2'),
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => rooms.saveRoomChanges(
          libraryId: _libraryId,
          rooms: captureAny(named: 'rooms'),
          beds: any(named: 'beds'),
          deletedRoomIds: any(named: 'deletedRoomIds'),
          deletedBedIds: captureAny(named: 'deletedBedIds'),
        ),
      ).captured;
      final savedRooms = captured[0] as List<PgRoom>;
      final deletedBedIds = captured[1] as List<String>;

      expect(deletedBedIds, ['b2']);
      expect(savedRooms.single.id, 'r101');
      expect(savedRooms.single.bedCount, 1);
    });
  });

  group('DeleteRoom', () {
    DeleteRoom build() => DeleteRoom(
      roomRepository: rooms,
      membershipRepository: memberships,
      libraryRepository: libraries,
    );

    test('refuses a room with any tenant', () async {
      final result = await build()(
        const DeleteRoomParams(libraryId: _libraryId, roomId: 'r101'),
      );

      result.fold(
        (failure) => expect(failure, isA<RoomInUseFailure>()),
        (_) => fail('expected a refusal'),
      );
    });

    test('deletes an empty room with its beds', () async {
      when(() => memberships.getActiveAndReservedMembershipsForLibrary(any()))
          .thenAnswer((_) async => const Right([]));

      final result = await build()(
        const DeleteRoomParams(libraryId: _libraryId, roomId: 'r102'),
      );

      expect(result.isRight(), isTrue);
      verify(
        () => rooms.saveRoomChanges(
          libraryId: _libraryId,
          rooms: any(named: 'rooms'),
          beds: any(named: 'beds'),
          deletedRoomIds: ['r102'],
          deletedBedIds: ['b3'],
        ),
      ).called(1);
    });
  });

  group('UpdateRoom', () {
    UpdateRoom build() => UpdateRoom(
      roomRepository: rooms,
      membershipRepository: memberships,
      libraryRepository: libraries,
    );

    UpdateRoomParams params({
      String roomNumber = '101',
      RoomSharing? sharing,
      double rent = 6000,
    }) => UpdateRoomParams(
      libraryId: _libraryId,
      roomId: 'r101',
      roomNumber: roomNumber,
      sharing: sharing ?? RoomSharing.standard(RoomSharingType.double),
      rentPerBed: rent,
    );

    test('refuses a rent of zero', () async {
      final result = await build()(params(rent: 0));

      result.fold(
        (failure) => expect(failure, isA<InvalidRoomSetupFailure>()),
        (_) => fail('expected a refusal'),
      );
    });

    test('refuses a number another room already uses', () async {
      final result = await build()(params(roomNumber: '102'));

      result.fold(
        (failure) => expect(failure, isA<DuplicateRoomNumbersFailure>()),
        (_) => fail('expected a refusal'),
      );
    });

    test('refuses shrinking past a held bed', () async {
      // Shrinking to one bed removes bed 2, so bed 2 is the held one here.
      when(() => memberships.getActiveAndReservedMembershipsForLibrary(any()))
          .thenAnswer((_) async => Right([_stayOn('b2')]));
      final result = await build()(
        params(sharing: RoomSharing.standard(RoomSharingType.single)),
      );

      result.fold(
        (failure) => expect(failure, isA<RoomInUseFailure>()),
        (_) => fail('expected a refusal'),
      );
    });

    test('grows the room by adding beds after the highest number', () async {
      final result = await build()(
        params(sharing: RoomSharing.standard(RoomSharingType.triple)),
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => rooms.saveRoomChanges(
          libraryId: _libraryId,
          rooms: captureAny(named: 'rooms'),
          beds: captureAny(named: 'beds'),
          deletedRoomIds: any(named: 'deletedRoomIds'),
          deletedBedIds: any(named: 'deletedBedIds'),
        ),
      ).captured;
      final savedRooms = captured[0] as List<PgRoom>;
      final savedBeds = captured[1] as List<PgBed>;

      expect(savedRooms.single.bedCount, 3);
      final added = savedBeds.where((b) => b.roomId == 'r101').toList()
        ..sort((a, b) => a.bedNumber.compareTo(b.bedNumber));
      expect(added.map((b) => b.bedNumber), ['1', '2', '3']);
      expect(added.every((b) => b.monthlyRent == 6000), isTrue);
    });
  });
}

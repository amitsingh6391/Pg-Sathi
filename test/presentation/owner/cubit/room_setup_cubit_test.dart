import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pg_manager/domain/entities/membership.dart';
import 'package:pg_manager/domain/entities/pg_bed.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/failures/room_setup_failures.dart';
import 'package:pg_manager/domain/repositories/membership_repository.dart';
import 'package:pg_manager/domain/room_setup/room_group.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';
import 'package:pg_manager/domain/usecases/create_room_inventory.dart';
import 'package:pg_manager/domain/usecases/delete_bed.dart';
import 'package:pg_manager/domain/usecases/delete_room.dart';
import 'package:pg_manager/domain/usecases/update_bed_rent.dart';
import 'package:pg_manager/domain/usecases/update_room.dart';
import 'package:pg_manager/domain/usecases/get_beds_by_library.dart';
import 'package:pg_manager/domain/usecases/get_rooms_by_library.dart';
import 'package:pg_manager/presentation/owner/cubit/room_setup_cubit.dart';
import 'package:pg_manager/presentation/owner/cubit/room_setup_state.dart';

class _MockGetRooms extends Mock implements GetRoomsByLibrary {}

class _MockGetBeds extends Mock implements GetBedsByLibrary {}

class _MockCreate extends Mock implements CreateRoomInventory {}

class _MockMemberships extends Mock implements MembershipRepository {}

class _MockUpdateRoom extends Mock implements UpdateRoom {}

class _MockDeleteRoom extends Mock implements DeleteRoom {}

class _MockUpdateBedRent extends Mock implements UpdateBedRent {}

class _MockDeleteBed extends Mock implements DeleteBed {}

RoomGroup _group(String id, List<String> rooms) => RoomGroup(
  id: id,
  roomNumbers: rooms,
  sharing: RoomSharing.standard(RoomSharingType.double),
  rentPerBed: 8000,
);

void main() {
  late _MockGetRooms getRooms;
  late _MockGetBeds getBeds;
  late _MockCreate create;
  late _MockMemberships memberships;
  late _MockUpdateRoom updateRoom;
  late _MockDeleteRoom deleteRoom;
  late _MockUpdateBedRent updateBedRent;
  late _MockDeleteBed deleteBed;

  setUpAll(() {
    registerFallbackValue(
      UpdateRoomParams(
        libraryId: 'x',
        roomId: 'r',
        roomNumber: '1',
        sharing: RoomSharing.standard(RoomSharingType.single),
        rentPerBed: 1,
      ),
    );
    registerFallbackValue(const DeleteRoomParams(libraryId: 'x', roomId: 'r'));
    registerFallbackValue(
      const UpdateBedRentParams(libraryId: 'x', bedId: 'b', monthlyRent: 1),
    );
    registerFallbackValue(const DeleteBedParams(libraryId: 'x', bedId: 'b'));
    registerFallbackValue(const GetRoomsByLibraryParams(libraryId: 'x'));
    registerFallbackValue(const GetBedsByLibraryParams(libraryId: 'x'));
    registerFallbackValue(
      const CreateRoomInventoryParams(libraryId: 'x', groups: []),
    );
  });

  setUp(() {
    getRooms = _MockGetRooms();
    getBeds = _MockGetBeds();
    create = _MockCreate();
    memberships = _MockMemberships();
    updateRoom = _MockUpdateRoom();
    deleteRoom = _MockDeleteRoom();
    updateBedRent = _MockUpdateBedRent();
    deleteBed = _MockDeleteBed();
    when(
      () => memberships.getActiveAndReservedMembershipsForLibrary(any()),
    ).thenAnswer((_) async => const Right([]));
    when(() => updateRoom(any())).thenAnswer((_) async => const Right(null));
    when(() => deleteRoom(any())).thenAnswer((_) async => const Right(null));
    when(
      () => updateBedRent(any()),
    ).thenAnswer((_) async => const Right(null));
    when(() => deleteBed(any())).thenAnswer((_) async => const Right(null));
    when(() => getBeds(any())).thenAnswer(
      (_) async => const Right([
        PgBed(
          id: 'b0',
          pgPropertyId: 'lib1',
          roomId: 'r0',
          bedNumber: '1',
          monthlyRent: 6000,
        ),
      ]),
    );
    when(() => getRooms(any())).thenAnswer(
      (_) async => Right([
        const PgRoom(
          id: 'r0',
          pgPropertyId: 'lib1',
          roomNumber: '100',
          bedCount: 1,
        ),
      ]),
    );
  });

  RoomSetupCubit build() => RoomSetupCubit(
    getRoomsByLibrary: getRooms,
    getBedsByLibrary: getBeds,
    createRoomInventory: create,
    membershipRepository: memberships,
    updateRoom: updateRoom,
    deleteRoom: deleteRoom,
    updateBedRent: updateBedRent,
    deleteBed: deleteBed,
  );

  test('load stores existing room numbers', () async {
    final cubit = build();
    await cubit.load('lib1');
    expect(cubit.state.status, RoomSetupStatus.ready);
    expect(cubit.state.existingRoomNumbers, {'100'});
    expect(cubit.state.savedRooms.map((r) => r.roomNumber), ['100']);
    expect(cubit.state.savedBedsOf('r0').length, 1);
    await cubit.close();
  });

  test('edit replaces only the chosen group and keeps the others', () async {
    final cubit = build();
    await cubit.load('lib1');
    cubit.addGroup(_group('g1', ['101']));
    cubit.addGroup(_group('g2', ['102']));

    cubit.startEditing('g1');
    cubit.updateGroup(_group('g1', ['110', '111']));

    expect(cubit.state.groups.map((g) => g.roomNumbers), [
      ['110', '111'],
      ['102'],
    ]);
    expect(cubit.state.editingGroupId, isNull);
    await cubit.close();
  });

  test('delete removes one group', () async {
    final cubit = build();
    await cubit.load('lib1');
    cubit.addGroup(_group('g1', ['101']));
    cubit.addGroup(_group('g2', ['102']));

    cubit.deleteGroup('g1');

    expect(cubit.state.groups.map((g) => g.id), ['g2']);
    await cubit.close();
  });

  test('submit creates rooms once, ignoring repeated taps', () async {
    final cubit = build();
    await cubit.load('lib1');
    cubit.addGroup(_group('g1', ['101']));

    when(() => create(any())).thenAnswer(
      (_) async => const Right(RoomSetupResult(roomCount: 1, bedCount: 2)),
    );

    final first = cubit.submit();
    final second = cubit.submit();
    await Future.wait([first, second]);

    verify(() => create(any())).called(1);
    expect(cubit.state.status, RoomSetupStatus.saved);
    expect(cubit.state.result?.bedCount, 2);
    await cubit.close();
  });

  test('a failed submit keeps the groups so the owner can retry', () async {
    final cubit = build();
    await cubit.load('lib1');
    cubit.addGroup(_group('g1', ['101']));

    when(() => create(any())).thenAnswer(
      (_) async =>
          Left(DuplicateRoomNumbersFailure(roomNumbers: const ['101'])),
    );

    await cubit.submit();

    expect(cubit.state.status, RoomSetupStatus.error);
    expect(cubit.state.failure, isA<DuplicateRoomNumbersFailure>());
    expect(cubit.state.groups, hasLength(1));
    await cubit.close();
  });

  test('load marks beds that have a tenant or a reservation', () async {
    when(
      () => memberships.getActiveAndReservedMembershipsForLibrary(any()),
    ).thenAnswer(
      (_) async => Right([
        Membership(
          id: 'm1',
          libraryId: 'lib1',
          plan: MembershipPlan.monthly,
          startDate: DateTime(2026, 1, 1),
          endDate: DateTime(2099, 1, 1),
          status: MembershipStatus.active,
          phoneNumber: '9999999999',
          bedId: 'b0',
        ),
      ]),
    );
    final cubit = build();
    await cubit.load('lib1');
    expect(cubit.state.isBedHeld('b0'), isTrue);
    expect(cubit.state.bedStatusText('b0'), 'Occupied');
    await cubit.close();
  });

  test('editRoom saves the change, reloads and confirms', () async {
    final cubit = build();
    await cubit.load('lib1');
    final group = RoomGroup(
      id: 'r0',
      roomNumbers: const ['105'],
      sharing: RoomSharing.standard(RoomSharingType.double),
      rentPerBed: 7000,
    );

    await cubit.editRoom('r0', group);

    final captured = verify(() => updateRoom(captureAny())).captured.single
        as UpdateRoomParams;
    expect(captured.roomId, 'r0');
    expect(captured.roomNumber, '105');
    expect(captured.rentPerBed, 7000);
    expect(cubit.state.notice?.message, 'Room updated');
    expect(cubit.state.notice?.isError, isFalse);
    verify(() => getRooms(any())).called(2);
    await cubit.close();
  });

  test('a refused delete keeps the rooms and shows the reason', () async {
    when(() => deleteRoom(any())).thenAnswer(
      (_) async => Left(RoomInUseFailure.forBed('Room 100 · Bed 1')),
    );
    final cubit = build();
    await cubit.load('lib1');

    await cubit.removeRoom('r0');

    expect(cubit.state.notice?.isError, isTrue);
    expect(cubit.state.notice?.message, contains('has a tenant'));
    expect(cubit.state.savedRooms, hasLength(1));
    verify(() => getRooms(any())).called(1);
    await cubit.close();
  });

  test('changeBedRent and removeBed report success', () async {
    final cubit = build();
    await cubit.load('lib1');

    await cubit.changeBedRent('b0', 6500);
    expect(cubit.state.notice?.message, 'Bed rent updated');

    await cubit.removeBed('b0');
    expect(cubit.state.notice?.message, 'Bed deleted');
    verify(() => updateBedRent(any())).called(1);
    verify(() => deleteBed(any())).called(1);
    await cubit.close();
  });
}

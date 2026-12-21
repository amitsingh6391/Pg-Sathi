import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pg_manager/domain/core/failure.dart';
import 'package:pg_manager/domain/entities/pg_room.dart';
import 'package:pg_manager/domain/entities/pg_room_inventory.dart';
import 'package:pg_manager/domain/failures/room_setup_failures.dart';
import 'package:pg_manager/domain/repositories/library_repository.dart';
import 'package:pg_manager/domain/repositories/room_repository.dart';
import 'package:pg_manager/domain/room_setup/room_group.dart';
import 'package:pg_manager/domain/room_setup/room_sharing.dart';
import 'package:pg_manager/domain/usecases/create_room_inventory.dart';
import 'package:pg_manager/domain/usecases/get_rooms_by_library.dart';

class _MockRoomRepository extends Mock implements RoomRepository {}

class _MockLibraryRepository extends Mock implements LibraryRepository {}

PgRoom _existing(String number) => PgRoom(
  id: 'existing-$number',
  pgPropertyId: 'lib1',
  roomNumber: number,
  bedCount: 2,
);

RoomGroup _group(String id, List<String> rooms, RoomSharingType type) =>
    RoomGroup(
      id: id,
      roomNumbers: rooms,
      sharing: RoomSharing.standard(type),
      rentPerBed: 8000,
    );

void main() {
  late _MockRoomRepository repository;
  late _MockLibraryRepository libraryRepository;
  late CreateRoomInventory useCase;
  var ids = 0;

  setUpAll(() {
    registerFallbackValue(<List<PgRoomInventory>>[]);
  });

  setUp(() {
    ids = 0;
    repository = _MockRoomRepository();
    when(() => repository.generateId()).thenAnswer((_) => 'id${ids++}');
    when(
      () => repository.commitRoomInventory(
        libraryId: any(named: 'libraryId'),
        batches: any(named: 'batches'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repository.getBedsByLibrary(any()),
    ).thenAnswer((_) async => const Right([]));
    libraryRepository = _MockLibraryRepository();
    when(
      () => libraryRepository.getLibraryById(any()),
    ).thenAnswer((_) async => const Right(null));
    useCase = CreateRoomInventory(
      roomRepository: repository,
      libraryRepository: libraryRepository,
    );
  });

  test('creates rooms and beds and reports the counts', () async {
    when(
      () => repository.getRoomsByLibrary('lib1'),
    ).thenAnswer((_) async => const Right([]));

    final result = await useCase(
      CreateRoomInventoryParams(
        libraryId: 'lib1',
        groups: [
          _group('g1', ['101', '105'], RoomSharingType.double),
          _group('g2', ['104'], RoomSharingType.single),
        ],
      ),
    );

    expect(result.isRight(), isTrue);
    result.fold((_) {}, (r) {
      expect(r.roomCount, 3);
      expect(r.bedCount, 5); // 2 + 2 + 1
    });
    verify(
      () => repository.commitRoomInventory(
        libraryId: 'lib1',
        batches: any(named: 'batches'),
      ),
    ).called(1);
  });

  test('blocks rooms that already exist and writes nothing', () async {
    when(
      () => repository.getRoomsByLibrary('lib1'),
    ).thenAnswer((_) async => Right([_existing('101')]));

    final result = await useCase(
      CreateRoomInventoryParams(
        libraryId: 'lib1',
        groups: [
          _group('g1', ['101', '102'], RoomSharingType.double),
        ],
      ),
    );

    expect(
      result.fold((f) => f, (_) => null),
      isA<DuplicateRoomNumbersFailure>(),
    );
    expect(
      (result.fold((f) => f, (_) => null) as DuplicateRoomNumbersFailure)
          .roomNumbers,
      ['101'],
    );
    verifyNever(
      () => repository.commitRoomInventory(
        libraryId: any(named: 'libraryId'),
        batches: any(named: 'batches'),
      ),
    );
  });

  test('blocks the same room number in two groups', () async {
    when(
      () => repository.getRoomsByLibrary('lib1'),
    ).thenAnswer((_) async => const Right([]));

    final result = await useCase(
      CreateRoomInventoryParams(
        libraryId: 'lib1',
        groups: [
          _group('g1', ['101'], RoomSharingType.double),
          _group('g2', ['101'], RoomSharingType.triple),
        ],
      ),
    );

    expect(
      result.fold((f) => f, (_) => null),
      isA<DuplicateRoomNumbersFailure>(),
    );
    verifyNever(
      () => repository.commitRoomInventory(
        libraryId: any(named: 'libraryId'),
        batches: any(named: 'batches'),
      ),
    );
  });

  test('rejects an empty setup', () async {
    final result = await useCase(
      const CreateRoomInventoryParams(libraryId: 'lib1', groups: []),
    );
    expect(result.fold((f) => f, (_) => null), isA<InvalidRoomSetupFailure>());
    verifyNever(() => repository.getRoomsByLibrary(any()));
  });

  test('returns the load failure without writing', () async {
    const failure = _LoadFailure();
    when(
      () => repository.getRoomsByLibrary('lib1'),
    ).thenAnswer((_) async => const Left(failure));

    final result = await useCase(
      CreateRoomInventoryParams(
        libraryId: 'lib1',
        groups: [
          _group('g1', ['101'], RoomSharingType.single),
        ],
      ),
    );

    expect(result.fold((f) => f, (_) => null), failure);
    verifyNever(
      () => repository.commitRoomInventory(
        libraryId: any(named: 'libraryId'),
        batches: any(named: 'batches'),
      ),
    );
  });

  test('GetRoomsByLibrary delegates to the repository', () async {
    final getRooms = GetRoomsByLibrary(roomRepository: repository);
    when(
      () => repository.getRoomsByLibrary('lib1'),
    ).thenAnswer((_) async => Right([_existing('101')]));

    final result = await getRooms(
      const GetRoomsByLibraryParams(libraryId: 'lib1'),
    );
    expect(result.getOrElse(() => const <PgRoom>[]).single.roomNumber, '101');
  });
}

class _LoadFailure extends Failure {
  const _LoadFailure() : super(message: 'load failed');
}

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pg_manager/domain/entities/library.dart';
import 'package:pg_manager/domain/failures/library_failures.dart';
import 'package:pg_manager/domain/repositories/library_repository.dart';
import 'package:pg_manager/domain/usecases/update_library.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late UpdateLibrary useCase;
  late MockLibraryRepository mockLibraryRepo;

  const ownerId = 'owner-123';

  final testLibrary = Library(
    id: 'library-123',
    ownerId: ownerId,
    name: 'Test Library',
    fullAddress: 'Test Full Address',
    area: 'Test Area',
    capacity: 50,
  );

  setUpAll(() {
    registerFallbackValue(testLibrary);
  });

  setUp(() {
    mockLibraryRepo = MockLibraryRepository();
    useCase = UpdateLibrary(libraryRepository: mockLibraryRepo);
  });

  group('UpdateLibrary', () {
    group('validation', () {
      test('should_return_failure_when_name_is_empty', () async {
        final invalidLibrary = testLibrary.copyWith(name: '');
        final result = await useCase(
          UpdateLibraryParams(library: invalidLibrary),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l, isA<InvalidLibraryDataFailure>()),
          (r) => fail('Should return failure'),
        );
      });
    });

    group('business rules', () {
      test('should_return_failure_when_library_not_found', () async {
        when(
          () => mockLibraryRepo.getLibraryByOwnerId(any()),
        ).thenAnswer((_) async => const Right(null));

        final result = await useCase(
          UpdateLibraryParams(
            library: testLibrary.copyWith(name: 'Updated Name'),
          ),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l, isA<LibraryNotFoundFailure>()),
          (r) => fail('Should return failure'),
        );
      });

      test('should_update_library_successfully', () async {
        when(
          () => mockLibraryRepo.getLibraryByOwnerId(any()),
        ).thenAnswer((_) async => Right(testLibrary));
        when(() => mockLibraryRepo.updateLibrary(any())).thenAnswer(
          (inv) async => Right(inv.positionalArguments[0] as Library),
        );

        final updatedLibrary = testLibrary.copyWith(name: 'Updated Name');
        final result = await useCase(
          UpdateLibraryParams(library: updatedLibrary),
        );

        expect(result.isRight(), true);
        result.fold(
          (l) => fail('Should not return failure'),
          (r) => expect(r.name, 'Updated Name'),
        );
      });

      test('should_not_touch_rooms_or_beds_when_capacity_changes', () async {
        when(
          () => mockLibraryRepo.getLibraryByOwnerId(any()),
        ).thenAnswer((_) async => Right(testLibrary));
        when(() => mockLibraryRepo.updateLibrary(any())).thenAnswer(
          (inv) async => Right(inv.positionalArguments[0] as Library),
        );

        final updatedLibrary = testLibrary.copyWith(capacity: 60);
        final result = await useCase(
          UpdateLibraryParams(library: updatedLibrary),
        );

        expect(result.isRight(), true);
        result.fold(
          (l) => fail('Should not return failure'),
          (r) => expect(r.capacity, 60),
        );
        verify(() => mockLibraryRepo.updateLibrary(any())).called(1);
      });
    });
  });
}

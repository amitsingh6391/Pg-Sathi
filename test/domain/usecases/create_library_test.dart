import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pg_manager/domain/entities/library.dart';
import 'package:pg_manager/domain/failures/library_failures.dart';
import 'package:pg_manager/domain/repositories/library_repository.dart';
import 'package:pg_manager/domain/usecases/create_library.dart';

class MockLibraryRepository extends Mock implements LibraryRepository {}

void main() {
  late CreateLibrary useCase;
  late MockLibraryRepository mockLibraryRepo;

  const ownerId = 'owner-123';
  const libraryId = 'library-123';
  const name = 'Test Library';
  const fullAddress = 'Test Full Address';
  const area = 'Test Area';
  const capacity = 50;

  final testLibrary = Library(
    id: libraryId,
    ownerId: ownerId,
    name: name,
    fullAddress: fullAddress,
    area: area,
    capacity: capacity,
  );

  setUpAll(() {
    registerFallbackValue(testLibrary);
  });

  setUp(() {
    mockLibraryRepo = MockLibraryRepository();
    useCase = CreateLibrary(libraryRepository: mockLibraryRepo);
  });

  group('CreateLibrary', () {
    group('validation', () {
      test('should_return_failure_when_name_is_empty', () async {
        final invalidLibrary = testLibrary.copyWith(name: '');
        final result = await useCase(
          CreateLibraryParams(library: invalidLibrary),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l, isA<InvalidLibraryDataFailure>()),
          (r) => fail('Should return failure'),
        );
        verifyNever(() => mockLibraryRepo.createLibrary(any()));
      });

      test('should_return_failure_when_name_is_too_short', () async {
        final invalidLibrary = testLibrary.copyWith(name: 'AB');
        final result = await useCase(
          CreateLibraryParams(library: invalidLibrary),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l.message, contains('at least 3 characters')),
          (r) => fail('Should return failure'),
        );
      });

      test('should_return_failure_when_area_is_empty', () async {
        final invalidLibrary = Library(
          id: libraryId,
          ownerId: ownerId,
          name: name,
          fullAddress: fullAddress,
          area: '',
          capacity: capacity,
        );
        final result = await useCase(
          CreateLibraryParams(library: invalidLibrary),
        );

        expect(result.isLeft(), true);
        result.fold(
          (l) => expect(l.message, contains('Area is required')),
          (r) => fail('Should return failure'),
        );
      });
    });

    group('business rules', () {
      test('should_create_library_without_touching_rooms_or_beds', () async {
        when(
          () => mockLibraryRepo.createLibrary(any()),
        ).thenAnswer((_) async => Right(testLibrary));

        final result = await useCase(CreateLibraryParams(library: testLibrary));

        expect(result.isRight(), true);
        result.fold(
          (l) => fail('Should not return failure'),
          (r) => expect(r.name, name),
        );
        verify(() => mockLibraryRepo.createLibrary(any())).called(1);
      });

      test('should_return_repository_failure_when_create_fails', () async {
        when(() => mockLibraryRepo.createLibrary(any())).thenAnswer(
          (_) async => const Left(InvalidLibraryDataFailure(message: 'boom')),
        );

        final result = await useCase(CreateLibraryParams(library: testLibrary));

        expect(result.isLeft(), true);
      });
    });
  });

  group('CreateLibraryParams', () {
    test('should_have_correct_props', () {
      final params = CreateLibraryParams(library: testLibrary);
      expect(params.props, [testLibrary]);
    });
  });
}

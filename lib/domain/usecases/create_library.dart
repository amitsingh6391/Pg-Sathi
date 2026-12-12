import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/library.dart';
import '../failures/library_failures.dart';
import '../repositories/library_repository.dart';

/// Use case for creating a library. Rooms and beds are set up separately
/// through the room setup flow.
class CreateLibrary implements UseCase<Library, CreateLibraryParams> {
  const CreateLibrary({required this.libraryRepository});

  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, Library>> call(CreateLibraryParams params) async {
    final library = params.library;

    // Validate using entity validation
    final validation = library.validate();
    if (!validation.isValid) {
      return Left(InvalidLibraryDataFailure(message: validation.errors.first));
    }

    // Create the library with createdAt
    final libraryToCreate = library.copyWith(
      createdAt: DateTime.now(),
      isProfileComplete: library.shouldBeProfileComplete,
    );

    // Create the library
    final createResult = await libraryRepository.createLibrary(libraryToCreate);

    return createResult.fold(
      (failure) => Left(failure),
      (createdLibrary) => Right(createdLibrary),
    );
  }
}

/// Parameters for CreateLibrary use case.
class CreateLibraryParams extends Equatable {
  const CreateLibraryParams({required this.library});

  final Library library;

  @override
  List<Object?> get props => [library];
}

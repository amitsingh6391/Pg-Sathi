import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/library.dart';
import '../failures/library_failures.dart';
import '../repositories/library_repository.dart';

/// Use case for updating a library.
class UpdateLibrary implements UseCase<Library, UpdateLibraryParams> {
  const UpdateLibrary({required this.libraryRepository});

  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, Library>> call(UpdateLibraryParams params) async {
    final library = params.library;

    // Validate using entity validation
    final validation = library.validate();
    if (!validation.isValid) {
      return Left(InvalidLibraryDataFailure(message: validation.errors.first));
    }

    // Get existing library to check capacity change
    final existingResult = await libraryRepository.getLibraryByOwnerId(
      library.ownerId,
    );

    return existingResult.fold((failure) => Left(failure), (
      existingLibrary,
    ) async {
      if (existingLibrary == null) {
        return const Left(
          LibraryNotFoundFailure(message: 'No library found to update'),
        );
      }

      // Update the library with new data
      final libraryToUpdate = library.copyWith(
        updatedAt: DateTime.now(),
        isProfileComplete: library.shouldBeProfileComplete,
      );

      // Update the library
      final updateResult = await libraryRepository.updateLibrary(
        libraryToUpdate,
      );

      return updateResult.fold(
        (failure) => Left(failure),
        (savedLibrary) => Right(savedLibrary),
      );
    });
  }
}

/// Parameters for UpdateLibrary use case.
class UpdateLibraryParams extends Equatable {
  const UpdateLibraryParams({required this.library});

  final Library library;

  @override
  List<Object?> get props => [library];
}

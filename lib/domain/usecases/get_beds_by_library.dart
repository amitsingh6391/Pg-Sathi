import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/pg_bed.dart';
import '../repositories/room_repository.dart';

/// Loads all beds of a PG, across every room.
class GetBedsByLibrary implements UseCase<List<PgBed>, GetBedsByLibraryParams> {
  const GetBedsByLibrary({required this.roomRepository});

  final RoomRepository roomRepository;

  @override
  Future<Either<Failure, List<PgBed>>> call(GetBedsByLibraryParams params) {
    return roomRepository.getBedsByLibrary(params.libraryId);
  }
}

class GetBedsByLibraryParams extends Equatable {
  const GetBedsByLibraryParams({required this.libraryId});

  final String libraryId;

  @override
  List<Object?> get props => [libraryId];
}

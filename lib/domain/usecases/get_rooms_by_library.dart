import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/pg_room.dart';
import '../repositories/room_repository.dart';

/// Loads all rooms of a PG.
class GetRoomsByLibrary
    implements UseCase<List<PgRoom>, GetRoomsByLibraryParams> {
  const GetRoomsByLibrary({required this.roomRepository});

  final RoomRepository roomRepository;

  @override
  Future<Either<Failure, List<PgRoom>>> call(GetRoomsByLibraryParams params) {
    return roomRepository.getRoomsByLibrary(params.libraryId);
  }
}

class GetRoomsByLibraryParams extends Equatable {
  const GetRoomsByLibraryParams({required this.libraryId});

  final String libraryId;

  @override
  List<Object?> get props => [libraryId];
}

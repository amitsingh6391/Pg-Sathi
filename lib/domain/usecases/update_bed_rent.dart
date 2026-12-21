import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/pg_bed.dart';
import '../failures/bed_failures.dart';
import '../failures/room_setup_failures.dart';
import '../repositories/room_repository.dart';

/// Sets the monthly rent of one bed. Stays already billed keep their rent.
class UpdateBedRent implements UseCase<void, UpdateBedRentParams> {
  const UpdateBedRent({required this.roomRepository});

  final RoomRepository roomRepository;

  @override
  Future<Either<Failure, void>> call(UpdateBedRentParams params) async {
    if (params.monthlyRent <= 0) {
      return const Left(
        InvalidRoomSetupFailure(message: 'Enter a rent greater than zero'),
      );
    }
    final bedsResult = await roomRepository.getBedsByLibrary(params.libraryId);
    final failure = bedsResult.fold<Failure?>(
      (failure) => failure,
      (_) => null,
    );
    if (failure != null) return Left(failure);
    final beds = bedsResult.getOrElse(() => const <PgBed>[]);
    final bed = beds.where((b) => b.id == params.bedId).firstOrNull;
    if (bed == null) return const Left(BedNotFoundFailure());

    return roomRepository.saveRoomChanges(
      libraryId: params.libraryId,
      beds: [
        bed.copyWith(
          monthlyRent: params.monthlyRent,
          updatedAt: DateTime.now(),
        ),
      ],
    );
  }
}

class UpdateBedRentParams extends Equatable {
  const UpdateBedRentParams({
    required this.libraryId,
    required this.bedId,
    required this.monthlyRent,
  });

  final String libraryId;
  final String bedId;
  final double monthlyRent;

  @override
  List<Object?> get props => [libraryId, bedId, monthlyRent];
}

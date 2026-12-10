import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/owner_interest.dart';
import '../repositories/owner_interest_repository.dart';

/// Marks an owner as interested or not interested, or clears the marker.
class SetOwnerInterest implements UseCase<void, SetOwnerInterestParams> {
  const SetOwnerInterest({required this.repository});

  final OwnerInterestRepository repository;

  @override
  Future<Either<Failure, void>> call(SetOwnerInterestParams params) {
    return repository.setOwnerInterest(
      ownerId: params.ownerId,
      interest: params.interest,
    );
  }
}

class SetOwnerInterestParams extends Equatable {
  const SetOwnerInterestParams({required this.ownerId, this.interest});

  final String ownerId;
  final OwnerInterest? interest;

  @override
  List<Object?> get props => [ownerId, interest];
}

import 'package:dartz/dartz.dart';

import '../core/failure.dart';
import '../entities/owner_interest.dart';

/// Stores the admin team's interest marker on an owner.
abstract class OwnerInterestRepository {
  /// Sets [interest] for [ownerId]. A null value clears the marker.
  Future<Either<Failure, void>> setOwnerInterest({
    required String ownerId,
    required OwnerInterest? interest,
  });
}

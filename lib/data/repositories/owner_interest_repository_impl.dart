import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../domain/core/failure.dart';
import '../../domain/entities/owner_interest.dart';
import '../../domain/repositories/owner_interest_repository.dart';
import '../failures/data_failures.dart';

/// Writes the interest marker to the owner's user document in Firestore.
class OwnerInterestRepositoryImpl implements OwnerInterestRepository {
  OwnerInterestRepositoryImpl(this._firestore);

  final FirebaseFirestore _firestore;

  @override
  Future<Either<Failure, void>> setOwnerInterest({
    required String ownerId,
    required OwnerInterest? interest,
  }) async {
    try {
      await _firestore.collection('users').doc(ownerId).update({
        'adminOwnerInterest': interest?.value ?? FieldValue.delete(),
      });
      return const Right(null);
    } catch (e) {
      return Left(
        UnknownFailure(message: 'Failed to update owner interest: $e'),
      );
    }
  }
}

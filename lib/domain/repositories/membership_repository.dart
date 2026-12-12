import 'package:dartz/dartz.dart';

import '../core/failure.dart';
import '../entities/membership.dart';

/// Repository interface for Membership aggregate.
abstract class MembershipRepository {
  /// Creates a new membership.
  Future<Either<Failure, Membership>> createMembership(Membership membership);

  /// Retrieves a membership by ID.
  Future<Either<Failure, Membership>> getMembershipById(String membershipId);

  /// Retrieves active or pending membership for a user in a library.
  Future<Either<Failure, Membership?>> getActiveMembershipByUserAndLibrary({
    required String userId,
    required String libraryId,
  });

  /// Retrieves all active memberships for a user in a library.
  Future<Either<Failure, List<Membership>>>
  getActiveMembershipsByUserAndLibrary({
    required String userId,
    required String libraryId,
  });

  /// Retrieves all memberships for a user.
  Future<Either<Failure, List<Membership>>> getMembershipsByUserId(
    String userId,
  );

  /// Retrieves all memberships for a library.
  Future<Either<Failure, List<Membership>>> getMembershipsByLibraryId(
    String libraryId,
  );

  /// Retrieves all active memberships for a library.
  Future<Either<Failure, List<Membership>>> getActiveMembershipsForLibrary(
    String libraryId,
  );

  /// Retrieves all active AND reserved (pendingPayment) memberships for a library.
  /// Used for owner dashboard to show complete bed status.
  Future<Either<Failure, List<Membership>>>
  getActiveAndReservedMembershipsForLibrary(String libraryId);

  /// Retrieves expired memberships for a library that still hold a bed.
  /// Used to show expired beds that can be reassigned.
  Future<Either<Failure, List<Membership>>>
  getExpiredMembershipsWithBedsForLibrary({
    required String libraryId,
    required DateTime currentDate,
  });

  /// Updates membership information.
  Future<Either<Failure, Membership>> updateMembership(Membership membership);

  /// Retrieves the most recent cancelled memberships for a library (newest
  /// first). Needed by the Cancelled tab, since cancelled stays are otherwise
  /// excluded from occupancy queries.
  Future<Either<Failure, List<Membership>>> getCancelledMembershipsForLibrary(
    String libraryId,
  );

  /// Retrieves all expired memberships that need status update.
  Future<Either<Failure, List<Membership>>> getExpiredMemberships(
    DateTime currentDate,
  );

  /// Retrieves all pending payment memberships that have expired reservations.
  Future<Either<Failure, List<Membership>>> getExpiredReservations(
    DateTime currentTime,
    Duration reservationDuration,
  );

  /// Batch updates membership statuses.
  Future<Either<Failure, void>> batchUpdateMembershipStatus(
    List<Membership> memberships,
  );

  /// Retrieves active memberships expiring within the specified threshold.
  /// Used for sending expiry reminders.
  Future<Either<Failure, List<Membership>>> getExpiringMemberships({
    required String libraryId,
    required DateTime currentDate,
    required int daysThreshold,
  });

  /// Retrieves all unregistered memberships (where userId is null) for a phone number.
  /// Used to sync memberships when student logs in.
  Future<Either<Failure, List<Membership>>> getUnregisteredMembershipsByPhone(
    String phoneNumber,
  );

  /// Retrieves all memberships (registered and unregistered) for a phone number.
  /// Used to find all memberships linked to a phone number.
  Future<Either<Failure, List<Membership>>> getMembershipsByPhoneNumber(
    String phoneNumber,
  );

  /// Retrieves all pending approval memberships for a library.
  /// These are memberships with pendingPayment status and paymentStatus = pending
  /// where paymentMethod is cash or upi.
  Future<Either<Failure, List<Membership>>> getPendingApprovalMemberships(
    String libraryId,
  );

  /// Retrieves all resident bed requests (pendingApproval) for a library.
  Future<Either<Failure, List<Membership>>> getPendingBedRequestMemberships(
    String libraryId,
  );

  /// Batch updates memberships to link them to a user ID.
  /// Used when student logs in and unregistered memberships need to be linked.
  Future<Either<Failure, void>> batchLinkMembershipsToUser({
    required String phoneNumber,
    required String userId,
  });

  /// Whether a bed has an active or reserved stay.
  Future<Either<Failure, bool>> isBedOccupied({
    required String libraryId,
    required String bedId,
  });

  /// All active or reserved stays in one bed.
  Future<Either<Failure, List<Membership>>> getMembershipsByBedId({
    required String libraryId,
    required String bedId,
  });

  /// Deletes a membership by ID.
  /// Used for admin cleanup operations.
  Future<Either<Failure, void>> deleteMembership(String membershipId);

  /// Gets active membership counts per library in a single bulk query.
  /// Returns a map of libraryId → active membership count.
  /// Used by admin screens instead of N individual per-library queries.
  Future<Either<Failure, Map<String, int>>>
  getActiveMembershipCountsByLibrary();
}

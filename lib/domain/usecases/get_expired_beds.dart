import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/user.dart';
import '../repositories/membership_repository.dart';
import '../repositories/user_repository.dart';
import 'get_occupied_beds.dart';

/// Use case for retrieving expired memberships with bed assignments.
/// Returns all expired memberships for a library that still have assigned beds.
/// No filtering is applied -- expired memberships stay visible until the owner
/// explicitly removes them.
class GetExpiredBeds
    implements UseCase<List<OccupiedBedInfo>, GetExpiredBedsParams> {
  const GetExpiredBeds({
    required this.membershipRepository,
    required this.userRepository,
  });

  final MembershipRepository membershipRepository;
  final UserRepository userRepository;

  @override
  Future<Either<Failure, List<OccupiedBedInfo>>> call(
    GetExpiredBedsParams params,
  ) async {
    if (params.libraryId.trim().isEmpty) {
      return const Right([]);
    }

    final result = await membershipRepository
        .getExpiredMembershipsWithBedsForLibrary(
          libraryId: params.libraryId,
          currentDate: params.currentDate,
        );

    return result.fold((failure) => Left(failure), (memberships) async {
      final membershipsWithBeds = memberships
          .where((m) => m.bedId != null && m.bedId!.isNotEmpty)
          .toList();

      // Collect all userIds for batch fetch
      final userIds = membershipsWithBeds
          .where((m) => m.userId != null)
          .map((m) => m.userId!)
          .toSet()
          .toList();

      Map<String, User> usersMap = {};
      if (userIds.isNotEmpty) {
        final usersResult = await userRepository.getUsersByIds(userIds);
        usersResult.fold((_) {}, (users) {
          usersMap = users;
        });
      }

      final expiredBeds = membershipsWithBeds.map((membership) {
        String? studentName;
        String? studentPhone = membership.phoneNumber;
        String? studentAvatarUrl;

        if (membership.userId != null) {
          final user = usersMap[membership.userId];
          if (user != null) {
            studentName = user.displayName;
            studentPhone = user.phone;
            studentAvatarUrl = user.avatarUrl;
          }
        } else {
          studentName = membership.studentName;
        }

        return OccupiedBedInfo(
          bedId: membership.bedId!,
          membership: membership,
          studentName: studentName,
          studentPhone: studentPhone,
          studentAvatarUrl: studentAvatarUrl,
        );
      }).toList();

      // Sort by expiry date (most recently expired first)
      expiredBeds.sort((a, b) {
        return b.membership.endDate.compareTo(a.membership.endDate);
      });

      return Right(expiredBeds);
    });
  }
}

/// Parameters for GetExpiredBeds use case.
class GetExpiredBedsParams extends Equatable {
  const GetExpiredBedsParams({
    required this.libraryId,
    required this.currentDate,
  });

  final String libraryId;
  final DateTime currentDate;

  @override
  List<Object?> get props => [libraryId, currentDate];
}

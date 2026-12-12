import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';

import '../core/core.dart';
import '../entities/user.dart';
import '../repositories/membership_repository.dart';
import '../repositories/user_repository.dart';
import 'get_occupied_beds.dart';

/// Use case for retrieving cancelled stays for a PG (Cancelled tab).
/// Cancelled stays are kept for records, not removed, so the owner can still
/// see who left and from which bed.
class GetCancelledBeds
    implements UseCase<List<OccupiedBedInfo>, GetCancelledBedsParams> {
  const GetCancelledBeds({
    required this.membershipRepository,
    required this.userRepository,
  });

  final MembershipRepository membershipRepository;
  final UserRepository userRepository;

  @override
  Future<Either<Failure, List<OccupiedBedInfo>>> call(
    GetCancelledBedsParams params,
  ) async {
    if (params.libraryId.trim().isEmpty) {
      return const Right([]);
    }

    final result = await membershipRepository
        .getCancelledMembershipsForLibrary(params.libraryId);

    return result.fold((failure) => Left(failure), (memberships) async {
      final userIds = memberships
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

      final cancelledBeds = memberships.map((membership) {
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

        // bedId/bedLabel are cleared on cancel to free the bed; show the
        // values captured at cancellation instead.
        final view = membership.copyWith(
          bedId: membership.cancelledBedId ?? membership.bedId,
          bedLabel: membership.cancelledBedLabel ?? membership.bedLabel,
        );

        return OccupiedBedInfo(
          bedId: view.bedId ?? '',
          membership: view,
          studentName: studentName,
          studentPhone: studentPhone,
          studentAvatarUrl: studentAvatarUrl,
        );
      }).toList();

      // Most recently cancelled first; legacy records fall back to createdAt.
      cancelledBeds.sort((a, b) {
        final aAt =
            a.membership.cancelledAt ?? a.membership.createdAt ?? DateTime(0);
        final bAt =
            b.membership.cancelledAt ?? b.membership.createdAt ?? DateTime(0);
        return bAt.compareTo(aAt);
      });

      return Right(cancelledBeds);
    });
  }
}

/// Parameters for GetCancelledBeds use case.
class GetCancelledBedsParams extends Equatable {
  const GetCancelledBedsParams({required this.libraryId});

  final String libraryId;

  @override
  List<Object?> get props => [libraryId];
}

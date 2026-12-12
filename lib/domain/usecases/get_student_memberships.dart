import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

import '../core/core.dart';
import '../entities/library.dart';
import '../entities/membership.dart';
import '../repositories/library_repository.dart';
import '../repositories/membership_repository.dart';

/// Use case for getting all memberships for a student.
///
/// Returns the student's current, upcoming and expired stays with library
/// details. Stays are grouped per library and bed, so one card is shown for
/// each bed the student holds.
class GetStudentMemberships
    implements
        UseCase<List<StudentMembershipInfo>, GetStudentMembershipsParams> {
  const GetStudentMemberships({
    required this.membershipRepository,
    required this.libraryRepository,
  });

  final MembershipRepository membershipRepository;
  final LibraryRepository libraryRepository;

  @override
  Future<Either<Failure, List<StudentMembershipInfo>>> call(
    GetStudentMembershipsParams params,
  ) async {
    final membershipsResult = await membershipRepository.getMembershipsByUserId(
      params.userId,
    );

    return membershipsResult.fold((failure) => Left(failure), (
      memberships,
    ) async {
      final now = DateTime.now();

      final validMemberships = memberships
          .where(
            (m) =>
                m.status == MembershipStatus.active ||
                m.status == MembershipStatus.pendingPayment ||
                m.status == MembershipStatus.pendingApproval ||
                m.status == MembershipStatus.expired ||
                (m.startDate.isAfter(now) &&
                    (m.status == MembershipStatus.pendingPayment ||
                        m.status == MembershipStatus.active)),
          )
          .toList();

      final libraryCache = <String, Library>{};
      final uniqueLibraryIds = validMemberships.map((m) => m.libraryId).toSet();
      await Future.wait(
        uniqueLibraryIds.map((id) async {
          final r = await libraryRepository.getLibraryById(id);
          r.fold((_) {}, (lib) {
            if (lib != null) libraryCache[id] = lib;
          });
        }),
      );

      // One group per bed. Memberships without a bed fall into their own group.
      final groups = <String, List<Membership>>{};
      for (final m in validMemberships) {
        final key = '${m.libraryId}_${m.bedId ?? m.id}';
        groups.putIfAbsent(key, () => []).add(m);
      }

      final sortedGroups = groups.values.toList()
        ..sort((a, b) => a.first.startDate.compareTo(b.first.startDate));

      final infos = <StudentMembershipInfo>[];

      for (final group in sortedGroups) {
        final expiredMemberships = group
            .where((m) => m.isExpired(now))
            .toList();

        // Current: has started (startDate <= now) and is active/pending
        final currentMemberships = group
            .where(
              (m) =>
                  !m.isExpired(now) &&
                  !m.startDate.isAfter(now) &&
                  (m.status == MembershipStatus.active ||
                      m.status == MembershipStatus.pendingPayment ||
                      m.status == MembershipStatus.pendingApproval),
            )
            .toList();

        // Upcoming: future start date and is active/pending
        final upcomingMemberships = group
            .where(
              (m) =>
                  m.startDate.isAfter(now) &&
                  (m.status == MembershipStatus.pendingPayment ||
                      m.status == MembershipStatus.pendingApproval ||
                      m.status == MembershipStatus.active),
            )
            .toList();

        Membership? primaryMembership;
        Membership? upcomingMembership;

        if (currentMemberships.isNotEmpty) {
          // Active first, then bed requests awaiting approval, then pending.
          currentMemberships.sort((a, b) {
            if (a.status == MembershipStatus.active &&
                b.status != MembershipStatus.active) {
              return -1;
            }
            if (b.status == MembershipStatus.active &&
                a.status != MembershipStatus.active) {
              return 1;
            }
            if (a.status == MembershipStatus.pendingApproval &&
                b.status != MembershipStatus.pendingApproval) {
              return -1;
            }
            if (b.status == MembershipStatus.pendingApproval &&
                a.status != MembershipStatus.pendingApproval) {
              return 1;
            }
            return a.startDate.compareTo(b.startDate);
          });

          primaryMembership = currentMemberships.first;

          if (primaryMembership.status == MembershipStatus.active) {
            final activePrimary = primaryMembership;
            final pendingCurrent = currentMemberships
                .skip(1)
                .where((m) => m.status == MembershipStatus.pendingPayment)
                .toList();

            if (pendingCurrent.isNotEmpty) {
              pendingCurrent.sort((a, b) => a.startDate.compareTo(b.startDate));
              upcomingMembership = pendingCurrent.first;
            } else {
              // Stacked active renewal: both have startDate <= now, so surface
              // the later one as upcoming on the card.
              final laterActive = currentMemberships
                  .skip(1)
                  .where(
                    (m) =>
                        m.status == MembershipStatus.active &&
                        !m.isExpired(now) &&
                        _day(
                          m.startDate,
                        ).isAfter(_day(activePrimary.startDate)),
                  )
                  .toList();
              if (laterActive.isNotEmpty) {
                laterActive.sort((a, b) => a.startDate.compareTo(b.startDate));
                upcomingMembership = laterActive.first;
              } else if (upcomingMemberships.isNotEmpty) {
                upcomingMemberships.sort(
                  (a, b) => a.startDate.compareTo(b.startDate),
                );
                upcomingMembership = upcomingMemberships.first;
              }
            }
          } else if (upcomingMemberships.isNotEmpty) {
            upcomingMemberships.sort(
              (a, b) => a.startDate.compareTo(b.startDate),
            );
            upcomingMembership = upcomingMemberships.first;
          }
        } else if (upcomingMemberships.isNotEmpty) {
          upcomingMemberships.sort(
            (a, b) => a.startDate.compareTo(b.startDate),
          );
          primaryMembership = upcomingMemberships.first;
          if (upcomingMemberships.length > 1) {
            upcomingMembership = upcomingMemberships[1];
          }
        }

        if (primaryMembership != null) {
          final library = await _getLibrary(
            primaryMembership.libraryId,
            libraryCache,
            libraryRepository,
          );
          final isCurrentActive =
              primaryMembership.status == MembershipStatus.active &&
              !primaryMembership.isExpired(now);

          infos.add(
            StudentMembershipInfo(
              membership: primaryMembership,
              library: library,
              libraryName: library?.name,
              daysRemaining: isCurrentActive
                  ? primaryMembership.daysRemaining(now)
                  : (primaryMembership.startDate.isAfter(now)
                        ? primaryMembership.daysRemaining(
                            primaryMembership.startDate,
                          )
                        : 0),
              isPendingPayment:
                  primaryMembership.status == MembershipStatus.pendingPayment,
              isPendingApproval:
                  primaryMembership.status == MembershipStatus.pendingApproval,
              isActive: isCurrentActive,
              isExpired: primaryMembership.isExpired(now),
              upcomingMembership: upcomingMembership,
            ),
          );
        }

        // Expired stays are shown separately unless the bed already has a
        // current or upcoming stay on this card, or a live active stay.
        for (final expiredMembership in expiredMemberships) {
          final shownOnCard =
              (primaryMembership != null) || (upcomingMembership != null);
          final hasLiveStay = currentMemberships.any(
            (m) => m.status == MembershipStatus.active && !m.isExpired(now),
          );
          if (shownOnCard || hasLiveStay) continue;

          final library = await _getLibrary(
            expiredMembership.libraryId,
            libraryCache,
            libraryRepository,
          );
          infos.add(
            StudentMembershipInfo(
              membership: expiredMembership,
              library: library,
              libraryName: library?.name,
              daysRemaining: 0,
              isPendingPayment: false,
              isActive: false,
              isExpired: true,
            ),
          );
        }
      }

      return Right(infos);
    });
  }

  Future<Library?> _getLibrary(
    String libraryId,
    Map<String, Library> libraryCache,
    LibraryRepository libraryRepository,
  ) async {
    if (libraryCache.containsKey(libraryId)) {
      return libraryCache[libraryId];
    }
    final libraryResult = await libraryRepository.getLibraryById(libraryId);
    Library? library;
    libraryResult.fold((_) {}, (lib) {
      if (lib != null) {
        library = lib;
        libraryCache[libraryId] = lib;
      }
    });
    return library;
  }

  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
}

/// Parameters for GetStudentMemberships use case.
class GetStudentMembershipsParams extends Equatable {
  const GetStudentMembershipsParams({required this.userId});

  final String userId;

  @override
  List<Object?> get props => [userId];
}

/// A student's stay in one bed, with library details.
class StudentMembershipInfo extends Equatable {
  const StudentMembershipInfo({
    required this.membership,
    required this.daysRemaining,
    required this.isPendingPayment,
    required this.isActive,
    required this.isExpired,
    this.library,
    this.libraryName,
    this.upcomingMembership,
    this.isPendingApproval = false,
  });

  final Membership membership;
  final int daysRemaining;
  final bool isPendingPayment;

  /// True when the resident's bed request is awaiting owner approval.
  final bool isPendingApproval;
  final bool isActive;
  final bool isExpired;

  /// The library entity for this membership.
  final Library? library;

  /// Name of the library for this membership.
  final String? libraryName;

  /// Upcoming stay in the same bed (if any), shown on the same card.
  final Membership? upcomingMembership;

  /// Whether there's an upcoming membership that needs payment.
  bool get hasUpcomingMembershipPendingPayment =>
      upcomingMembership != null &&
      upcomingMembership!.status == MembershipStatus.pendingPayment;

  /// Monthly rent of the bed, as agreed when the stay was assigned.
  double get monthlyRent => membership.monthlyRent ?? 0;

  /// Amount to pay: bed rent for the stay length, less discount. Partial
  /// payments return the remaining balance.
  double get paymentAmount {
    final months = membership.effectiveDurationInDays / 30.0;
    final baseAmount = monthlyRent * months;

    final discount = membership.paymentBreakdown?.discount ?? 0.0;
    final amountAfterDiscount = (baseAmount - discount).clamp(
      0.0,
      double.infinity,
    );

    if (hasPartialPayment && membership.paymentBreakdown != null) {
      return membership.paymentBreakdown!.amountRemaining;
    }
    return amountAfterDiscount;
  }

  /// Formatted validity date (end date).
  DateTime get validTill => membership.endDate;

  /// Formatted valid till string.
  String get validTillFormatted =>
      DateFormat('MMM dd, yyyy').format(membership.endDate);

  /// Bed name for display, e.g. "101 · Bed 2".
  String get bedLabel => membership.bedLabel ?? 'Not assigned';

  /// Check if membership has partial payment.
  bool get hasPartialPayment => membership.hasPartialPayment;

  /// Remaining balance if partial payment.
  double get remainingBalance {
    if (membership.paymentBreakdown != null) {
      return membership.paymentBreakdown!.amountRemaining;
    }
    return 0.0;
  }

  @override
  List<Object?> get props => [
    membership,
    daysRemaining,
    isPendingPayment,
    isPendingApproval,
    isActive,
    isExpired,
    library,
    libraryName,
    upcomingMembership,
  ];
}

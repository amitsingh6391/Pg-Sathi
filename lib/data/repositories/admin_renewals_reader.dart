import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/revenue_stats.dart';

/// Builds the upcoming and lapsed renewal lists for admin revenue analytics.
///
/// Subscriptions are owner-level and store no owner or library details, so
/// names and phone numbers are joined in from `users` and `libraries`. One
/// pass over the subscriptions feeds both lists; results are cached briefly
/// because both repository methods are usually requested together.
class AdminRenewalsReader {
  AdminRenewalsReader(this.firestore);

  final FirebaseFirestore firestore;

  static const _cacheDuration = Duration(minutes: 5);
  static const _lapsedLimit = 50;
  static const _inactiveAfterDays = 7;

  ({UpcomingRenewals upcoming, List<FailedRenewal> lapsed})? _cached;
  DateTime? _cachedAt;

  Future<({UpcomingRenewals upcoming, List<FailedRenewal> lapsed})> load(
    DateTime now,
  ) async {
    final cached = _cached;
    if (cached != null && now.difference(_cachedAt!) < _cacheDuration) {
      return cached;
    }

    final results = await Future.wait([
      firestore
          .collection('subscriptions')
          .where('status', whereIn: ['active', 'expired'])
          .get(),
      firestore.collection('users').where('role', isEqualTo: 'owner').get(),
      firestore.collection('libraries').get(),
    ]);

    final owners = {for (final d in results[1].docs) d.id: d.data()};
    final libraries = {for (final d in results[2].docs) d.id: d.data()};
    final libraryByOwner = <String, Map<String, dynamic>>{};
    for (final data in libraries.values) {
      final ownerId = data['ownerId'] as String?;
      if (ownerId != null) libraryByOwner.putIfAbsent(ownerId, () => data);
    }

    // Latest-ending subscription per owner, and whether it is running now.
    final latestByOwner = <String, _Sub>{};
    for (final doc in results[0].docs) {
      final data = doc.data();
      final endDate = (data['endDate'] as Timestamp?)?.toDate();
      final amount = (data['finalAmount'] as num?)?.toDouble() ?? 0;
      final ownerId = data['ownerId'] as String?;
      if (endDate == null || ownerId == null || amount <= 0) continue;
      if (data['isAdminBypassed'] == true) continue;

      final sub = _Sub(
        id: doc.id,
        ownerId: ownerId,
        libraryId: data['libraryId'] as String? ?? '',
        endDate: endDate,
        amount: amount,
      );
      final current = latestByOwner[ownerId];
      if (current == null || endDate.isAfter(current.endDate)) {
        latestByOwner[ownerId] = sub;
      }
    }

    final in7 = now.add(const Duration(days: 7));
    final in15 = now.add(const Duration(days: 15));
    final in30 = now.add(const Duration(days: 30));

    final next7 = <RenewalInfo>[];
    final next15 = <RenewalInfo>[];
    final next30 = <RenewalInfo>[];
    final lapsed = <FailedRenewal>[];

    for (final sub in latestByOwner.values) {
      final owner = owners[sub.ownerId];
      final library = libraries[sub.libraryId] ?? libraryByOwner[sub.ownerId];
      final ownerName = owner?['name'] as String? ?? 'Unknown';
      final ownerPhone = owner?['phone'] as String? ?? '';
      final libraryName = library?['name'] as String? ?? 'Unknown Library';

      if (sub.endDate.isBefore(now)) {
        lapsed.add(
          FailedRenewal(
            subscriptionId: sub.id,
            libraryId: sub.libraryId,
            libraryName: libraryName,
            ownerName: ownerName,
            ownerPhone: ownerPhone,
            expiredDate: sub.endDate,
            missedAmount: sub.amount,
            daysSinceExpiry: now.difference(sub.endDate).inDays,
          ),
        );
        continue;
      }
      if (sub.endDate.isAfter(in30)) continue;

      final lastActivity = (library?['lastActivityAt'] as Timestamp?)?.toDate();
      final renewal = RenewalInfo(
        subscriptionId: sub.id,
        libraryId: sub.libraryId,
        libraryName: libraryName,
        ownerName: ownerName,
        ownerPhone: ownerPhone,
        renewalDate: sub.endDate,
        renewalAmount: sub.amount,
        isAtRisk:
            lastActivity != null &&
            now.difference(lastActivity).inDays >= _inactiveAfterDays,
      );
      if (sub.endDate.isBefore(in7)) {
        next7.add(renewal);
      } else if (sub.endDate.isBefore(in15)) {
        next15.add(renewal);
      } else {
        next30.add(renewal);
      }
    }

    int byDate(RenewalInfo a, RenewalInfo b) =>
        a.renewalDate.compareTo(b.renewalDate);
    next7.sort(byDate);
    next15.sort(byDate);
    next30.sort(byDate);
    lapsed.sort((a, b) => b.expiredDate.compareTo(a.expiredDate));

    final result = (
      upcoming: UpcomingRenewals(
        next7Days: next7,
        next15Days: next15,
        next30Days: next30,
      ),
      lapsed: lapsed.take(_lapsedLimit).toList(growable: false),
    );
    _cached = result;
    _cachedAt = now;
    return result;
  }
}

class _Sub {
  const _Sub({
    required this.id,
    required this.ownerId,
    required this.libraryId,
    required this.endDate,
    required this.amount,
  });

  final String id;
  final String ownerId;
  final String libraryId;
  final DateTime endDate;
  final double amount;
}

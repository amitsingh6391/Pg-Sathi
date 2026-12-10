import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/whatsapp_credits.dart';
import '../../domain/entities/whatsapp_revenue_stats.dart';

/// Reads WhatsApp purchase revenue and live wallet balances for admin analytics.
/// Results are cached for 5 minutes to avoid re-reading the entire collection
/// on every dashboard load.
class AdminWhatsAppRevenueReader {
  AdminWhatsAppRevenueReader(this.firestore);

  final FirebaseFirestore firestore;

  // Cache fields
  WhatsAppRevenueStats? _cached;
  DateTime? _cacheTimestamp;
  static const _cacheDuration = Duration(minutes: 5);

  /// Returns cached stats if fresh, otherwise fetches from Firestore.
  Future<WhatsAppRevenueStats> load(DateTime now) async {
    if (_cached != null &&
        _cacheTimestamp != null &&
        now.difference(_cacheTimestamp!) < _cacheDuration) {
      return _cached!;
    }

    final results = await Future.wait([
      firestore.collection('whatsapp_credit_purchases').get(),
      firestore.collection('whatsapp_credits').get(),
      firestore.collection('libraries').get(),
    ]);

    final purchases = results[0];
    final wallets = results[1];
    final libraries = results[2];
    final today = DateTime(now.year, now.month, now.day);
    final weekAgo = today.subtract(const Duration(days: 6));
    final monthStart = DateTime(now.year, now.month, 1);
    final monthlyRevenue = <String, double>{};
    final dailyRevenue = <String, double>{};
    final purchasesByOwner = <String, _OwnerPurchaseAggregate>{};

    double todayRevenue = 0;
    double weekRevenue = 0;
    double monthRevenue = 0;
    double lifetimeRevenue = 0;
    var creditsPurchased = 0;

    for (final doc in purchases.docs) {
      final data = doc.data();
      final ownerId = data['ownerId'] as String? ?? '';
      final amount = (data['amountPaid'] as num?)?.toDouble() ?? 0;
      final credits = (data['credits'] as num?)?.toInt() ?? 0;
      final createdAt = (data['createdAt'] as Timestamp?)?.toDate();
      if (amount < 0) continue;

      lifetimeRevenue += amount;
      creditsPurchased += credits;
      if (createdAt != null) {
        if (!createdAt.isBefore(today)) todayRevenue += amount;
        if (!createdAt.isBefore(weekAgo)) weekRevenue += amount;
        if (!createdAt.isBefore(monthStart)) monthRevenue += amount;
        final key = _monthKey(createdAt);
        monthlyRevenue[key] = (monthlyRevenue[key] ?? 0) + amount;
        final dayKey = _dayKey(createdAt);
        dailyRevenue[dayKey] = (dailyRevenue[dayKey] ?? 0) + amount;
      }

      if (ownerId.isNotEmpty) {
        purchasesByOwner.putIfAbsent(ownerId, _OwnerPurchaseAggregate.new)
          ..credits += credits
          ..amount += amount
          ..count += 1;
      }
    }

    final libraryByOwner = <String, String>{};
    for (final doc in libraries.docs) {
      final data = doc.data();
      final ownerId = data['ownerId'] as String? ?? '';
      if (ownerId.isNotEmpty) {
        libraryByOwner[ownerId] = data['name'] as String? ?? 'Unknown Library';
      }
    }

    final walletByOwner = <String, Map<String, dynamic>>{
      for (final doc in wallets.docs) doc.id: doc.data(),
    };
    final ownerIds = {...walletByOwner.keys, ...purchasesByOwner.keys};
    final usage = ownerIds.map((ownerId) {
      final wallet = walletByOwner[ownerId] ?? const <String, dynamic>{};
      final purchase = purchasesByOwner[ownerId] ?? _OwnerPurchaseAggregate();
      return LibraryWhatsAppCreditUsage(
        ownerId: ownerId,
        libraryName: libraryByOwner[ownerId] ?? 'Unknown Library',
        totalCredits:
            (wallet['totalCredits'] as num?)?.toInt() ??
            WhatsAppCredits.freeCredits + purchase.credits,
        usedCredits: (wallet['usedCredits'] as num?)?.toInt() ?? 0,
        purchasedCredits: purchase.credits,
        purchaseCount: purchase.count,
        amountSpent: purchase.amount,
      );
    }).toList()..sort((a, b) => b.amountSpent.compareTo(a.amountSpent));

    final result = WhatsAppRevenueStats(
      todayRevenue: todayRevenue,
      weekRevenue: weekRevenue,
      monthRevenue: monthRevenue,
      lifetimeRevenue: lifetimeRevenue,
      purchaseCount: purchases.docs.length,
      creditsPurchased: creditsPurchased,
      monthlyData: _monthlyPoints(monthlyRevenue, now),
      dailyData: _dailyPoints(dailyRevenue, now),
      libraryUsage: usage,
    );

    _cached = result;
    _cacheTimestamp = now;
    return result;
  }

  /// Clears the cache (e.g. after a purchase is made).
  void invalidateCache() {
    _cached = null;
    _cacheTimestamp = null;
  }

  List<MonthlyWhatsAppRevenuePoint> _monthlyPoints(
    Map<String, double> values,
    DateTime now,
  ) {
    return List.generate(12, (index) {
      final date = DateTime(now.year, now.month - (11 - index), 1);
      return MonthlyWhatsAppRevenuePoint(
        date: date,
        revenue: values[_monthKey(date)] ?? 0,
      );
    });
  }

  String _monthKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}';

  String _dayKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  List<DailyWhatsAppRevenuePoint> _dailyPoints(
    Map<String, double> values,
    DateTime now,
  ) {
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (index) {
      final date = today.subtract(Duration(days: 6 - index));
      final key = _dayKey(date);
      return DailyWhatsAppRevenuePoint(date: date, revenue: values[key] ?? 0);
    });
  }
}

class _OwnerPurchaseAggregate {
  int credits = 0;
  int count = 0;
  double amount = 0;
}

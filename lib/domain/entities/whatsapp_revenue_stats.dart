import 'package:equatable/equatable.dart';

/// Admin-facing revenue and wallet analytics for WhatsApp credits.
class WhatsAppRevenueStats extends Equatable {
  const WhatsAppRevenueStats({
    this.todayRevenue = 0,
    this.weekRevenue = 0,
    this.monthRevenue = 0,
    this.lifetimeRevenue = 0,
    this.purchaseCount = 0,
    this.creditsPurchased = 0,
    this.monthlyData = const [],
    this.dailyData = const [],
    this.libraryUsage = const [],
  });

  final double todayRevenue;
  final double weekRevenue;
  final double monthRevenue;
  final double lifetimeRevenue;
  final int purchaseCount;
  final int creditsPurchased;
  final List<MonthlyWhatsAppRevenuePoint> monthlyData;
  final List<DailyWhatsAppRevenuePoint> dailyData;
  final List<LibraryWhatsAppCreditUsage> libraryUsage;

  @override
  List<Object?> get props => [
    todayRevenue,
    weekRevenue,
    monthRevenue,
    lifetimeRevenue,
    purchaseCount,
    creditsPurchased,
    monthlyData,
    dailyData,
    libraryUsage,
  ];
}

class DailyWhatsAppRevenuePoint extends Equatable {
  const DailyWhatsAppRevenuePoint({required this.date, required this.revenue});

  final DateTime date;
  final double revenue;

  @override
  List<Object?> get props => [date, revenue];
}

class MonthlyWhatsAppRevenuePoint extends Equatable {
  const MonthlyWhatsAppRevenuePoint({
    required this.date,
    required this.revenue,
  });

  final DateTime date;
  final double revenue;

  @override
  List<Object?> get props => [date, revenue];
}

class LibraryWhatsAppCreditUsage extends Equatable {
  const LibraryWhatsAppCreditUsage({
    required this.ownerId,
    required this.libraryName,
    required this.totalCredits,
    required this.usedCredits,
    required this.purchasedCredits,
    required this.purchaseCount,
    required this.amountSpent,
  });

  final String ownerId;
  final String libraryName;
  final int totalCredits;
  final int usedCredits;
  final int purchasedCredits;
  final int purchaseCount;
  final double amountSpent;

  int get remainingCredits {
    final remaining = totalCredits - usedCredits;
    return remaining > 0 ? remaining : 0;
  }

  double get consumptionPercent {
    if (totalCredits <= 0) return 0;
    return (usedCredits / totalCredits * 100).clamp(0, 100);
  }

  @override
  List<Object?> get props => [
    ownerId,
    libraryName,
    totalCredits,
    usedCredits,
    purchasedCredits,
    purchaseCount,
    amountSpent,
  ];
}

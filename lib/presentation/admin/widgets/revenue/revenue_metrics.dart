import 'package:intl/intl.dart';

import '../../../../domain/entities/revenue_stats.dart';

String formatAmount(double amount) =>
    NumberFormat('#,##,###', 'en_IN').format(amount.round());

String formatCompact(double amount) {
  if (amount >= 100000) return '${(amount / 100000).toStringAsFixed(1)}L';
  if (amount >= 1000) return '${(amount / 1000).toStringAsFixed(1)}K';
  return amount.toStringAsFixed(0);
}

/// Percent change from [previous] to [current]; 0 when both are 0.
double growthPercent(double previous, double current) {
  if (previous == 0) return current > 0 ? 100.0 : 0.0;
  return ((current - previous) / previous) * 100;
}

/// Combined (subscriptions + add-ons) revenue for each of the last 12 months,
/// oldest first. The last entry is the current, still-incomplete month.
List<double> combinedMonthlyRevenue(RevenueStats stats) =>
    stats.monthlyBySource.map((m) => m.total).toList(growable: false);

/// Revenue growth of the current month so far vs the previous full month.
double monthlyRevenueGrowth(RevenueStats stats) {
  final months = combinedMonthlyRevenue(stats);
  if (months.length < 2) return 0;
  return growthPercent(months[months.length - 2], months.last);
}

/// Growth of each completed month over the one before it, oldest first.
/// `percent` is null when the earlier month had no revenue.
List<({DateTime date, double? percent})> monthlyGrowthSeries(
  RevenueStats stats,
) {
  final months = combinedMonthlyRevenue(stats);
  final series = <({DateTime date, double? percent})>[];
  // Index 0 has no predecessor; the last index is the incomplete month.
  for (var i = 1; i < months.length - 1; i++) {
    series.add((
      date: stats.monthlyData[i].date,
      percent: months[i - 1] > 0
          ? growthPercent(months[i - 1], months[i])
          : null,
    ));
  }
  return series;
}

/// Current month's revenue extrapolated to month end at the pace so far.
double projectedMonthRevenue(RevenueStats stats, DateTime now) {
  final months = combinedMonthlyRevenue(stats);
  if (months.isEmpty) return 0;
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
  return months.last / now.day * daysInMonth;
}

/// The last [count] items of [list] (all of them when it is shorter).
List<T> lastN<T>(List<T> list, int count) =>
    list.length <= count ? list : list.sublist(list.length - count);

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// Bar chart of the last 7 days of revenue.
class RevenueDayChart extends StatelessWidget {
  const RevenueDayChart({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    // Days with no payments must render as \u20B90 \u2014 never fabricate values.
    final days = stats.dailyRevenueData
        .map((p) => _DayData(date: p.date, revenue: p.revenue))
        .toList(growable: false);
    final dailyTotal = days.fold<double>(0, (sum, d) => sum + d.revenue);

    final maxY = days.fold<double>(
      0,
      (max, d) => d.revenue > max ? d.revenue : max,
    );
    if (days.isEmpty || maxY == 0) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppUIConstants.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppUIConstants.border),
        ),
        child: Center(
          child: Text(
            days.isEmpty
                ? 'No daily data available'
                : 'No payments in the last 7 days',
            style: TextStyle(color: AppUIConstants.textSecondary),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Last 7 Days',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                '₹${formatCompact(dailyTotal)} total',
                style: TextStyle(
                  fontSize: 12,
                  color: AppUIConstants.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY > 0 ? maxY * 1.2 : 100,
                gridData: const FlGridData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= days.length) return const SizedBox();
                        final isToday = i == days.length - 1;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            isToday
                                ? 'Today'
                                : DateFormat('EEE').format(days[i].date),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: isToday
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: isToday
                                  ? AppUIConstants.success
                                  : AppUIConstants.textSecondary,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: days.asMap().entries.map((entry) {
                  final isToday = entry.key == days.length - 1;
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value.revenue,
                        width: 24,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                        color: isToday
                            ? AppUIConstants.success
                            : AppUIConstants.success.withValues(alpha: 0.4),
                      ),
                    ],
                  );
                }).toList(),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, gIdx, rod, rIdx) {
                      final i = group.x;
                      if (i < 0 || i >= days.length) return null;
                      final d = days[i];
                      return BarTooltipItem(
                        '${DateFormat('EEE, MMM d').format(d.date)}\n₹${formatAmount(d.revenue)}',
                        const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayData {
  const _DayData({required this.date, required this.revenue});

  final DateTime date;
  final double revenue;
}

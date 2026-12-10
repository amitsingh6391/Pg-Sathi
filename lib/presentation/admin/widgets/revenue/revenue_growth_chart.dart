import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// Bar chart of new paying owners per month.
class RevenueGrowthChart extends StatelessWidget {
  const RevenueGrowthChart({super.key, required this.stats, this.months = 12});

  final RevenueStats stats;

  /// How many recent months to plot.
  final int months;

  @override
  Widget build(BuildContext context) {
    final data = lastN(stats.monthlySubscriptionData, months);
    if (data.length < 2) {
      return Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppUIConstants.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppUIConstants.border),
        ),
        child: Center(
          child: Text(
            'Not enough data',
            style: TextStyle(color: AppUIConstants.textSecondary),
          ),
        ),
      );
    }

    final maxY = data.fold<int>(0, (max, d) => d.count > max ? d.count : max);
    // paidLibraries is keyed by owner: unique owners that ever paid
    final totalLibraries = stats.paidLibraries;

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
                'Customer Growth',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              Text(
                '$totalLibraries paying owners',
                style: TextStyle(
                  fontSize: 12,
                  color: AppUIConstants.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Owners making their first payment each month',
            style: TextStyle(fontSize: 10, color: AppUIConstants.textTertiary),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY > 0 ? (maxY * 1.2).toDouble() : 10,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: maxY > 4 ? (maxY / 4).toDouble() : 1,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: AppUIConstants.border, strokeWidth: 1),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      getTitlesWidget: (value, meta) {
                        return Text(
                          value.toInt().toString(),
                          style: TextStyle(
                            fontSize: 9,
                            color: AppUIConstants.textSecondary,
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i < 0 || i >= data.length) return const SizedBox();
                        final isCurrent = i == data.length - 1;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            DateFormat('MMM').format(data[i].date),
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: isCurrent
                                  ? FontWeight.w700
                                  : FontWeight.normal,
                              color: isCurrent
                                  ? AppUIConstants.accent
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
                barGroups: data.asMap().entries.map((entry) {
                  final isCurrent = entry.key == data.length - 1;
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: entry.value.count.toDouble(),
                        width: 18,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(4),
                        ),
                        color: isCurrent
                            ? AppUIConstants.accent
                            : AppUIConstants.accent.withValues(alpha: 0.4),
                      ),
                    ],
                  );
                }).toList(),
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, gIdx, rod, rIdx) {
                      final i = group.x;
                      if (i < 0 || i >= data.length) return null;
                      final d = data[i];
                      return BarTooltipItem(
                        '${DateFormat('MMM yy').format(d.date)}\n${d.count} new paying owners',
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

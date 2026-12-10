import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_card.dart';
import 'revenue_metrics.dart';

/// Month-over-month revenue growth for each completed month.
class RevenueGrowthTrendChart extends StatelessWidget {
  const RevenueGrowthTrendChart({
    super.key,
    required this.stats,
    this.months = 12,
  });

  final RevenueStats stats;

  /// How many recent months to plot.
  final int months;

  // Bars are capped so one huge swing from a tiny base doesn't flatten the rest.
  static const _cap = 100.0;

  @override
  Widget build(BuildContext context) {
    final series = lastN(monthlyGrowthSeries(stats), months);
    final known = series.where((p) => p.percent != null).toList();

    return RevenueCard(
      title: 'Monthly Growth',
      subtitle:
          'Revenue change vs previous month (completed months, all sources)',
      child: known.isEmpty
          ? Center(
              child: Text(
                'Not enough history yet',
                style: TextStyle(color: AppUIConstants.textSecondary),
              ),
            )
          : SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  minY: -_cap,
                  maxY: _cap,
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: 50,
                    getDrawingHorizontalLine: (v) => FlLine(
                      color: v == 0
                          ? AppUIConstants.textTertiary
                          : AppUIConstants.border,
                      strokeWidth: v == 0 ? 1.5 : 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 36,
                        interval: 50,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()}%',
                          style: TextStyle(
                            fontSize: 9,
                            color: AppUIConstants.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= series.length) {
                            return const SizedBox();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              DateFormat('MMM').format(series[i].date),
                              style: TextStyle(
                                fontSize: 9,
                                color: AppUIConstants.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < series.length; i++)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: (series[i].percent ?? 0).clamp(-_cap, _cap),
                            width: 16,
                            borderRadius: BorderRadius.circular(3),
                            color: (series[i].percent ?? 0) >= 0
                                ? AppUIConstants.success
                                : AppUIConstants.error,
                          ),
                        ],
                      ),
                  ],
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, _, rod, _) {
                        final p = series[group.x];
                        final text = p.percent == null
                            ? 'No prior revenue'
                            : '${p.percent! >= 0 ? '+' : ''}${p.percent!.toStringAsFixed(1)}%';
                        return BarTooltipItem(
                          '${DateFormat('MMM yy').format(p.date)}\n$text',
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

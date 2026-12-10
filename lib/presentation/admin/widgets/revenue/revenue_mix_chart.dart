import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_card.dart';
import 'revenue_metrics.dart';

/// Lifetime revenue split by source (subscriptions vs WhatsApp credits).
class RevenueMixChart extends StatelessWidget {
  const RevenueMixChart({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    final slices = [
      _Slice('Subscriptions', stats.lifetimeRevenue, AppUIConstants.primary),
      _Slice(
        'WhatsApp',
        stats.whatsAppRevenue.lifetimeRevenue,
        AppUIConstants.success,
      ),
    ].where((s) => s.amount > 0).toList();
    final total = slices.fold<double>(0, (sum, s) => sum + s.amount);

    return RevenueCard(
      title: 'Revenue Mix',
      subtitle: 'Lifetime revenue by source',
      trailing: '₹${formatCompact(total)}',
      child: total == 0
          ? Center(
              child: Text(
                'No revenue yet',
                style: TextStyle(color: AppUIConstants.textSecondary),
              ),
            )
          : Row(
              children: [
                SizedBox(
                  width: 130,
                  height: 130,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 34,
                      sections: [
                        for (final s in slices)
                          PieChartSectionData(
                            value: s.amount,
                            color: s.color,
                            radius: 22,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      for (final s in slices)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  s.label,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                              Text(
                                '${(s.amount / total * 100).toStringAsFixed(0)}%  ₹${formatCompact(s.amount)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppUIConstants.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Slice {
  const _Slice(this.label, this.amount, this.color);

  final String label;
  final double amount;
  final Color color;
}

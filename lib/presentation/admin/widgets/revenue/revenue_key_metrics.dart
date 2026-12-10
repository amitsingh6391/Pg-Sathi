import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// Headline business metrics: ARR, revenue per owner, conversion, projection.
class RevenueKeyMetrics extends StatelessWidget {
  const RevenueKeyMetrics({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    final months = combinedMonthlyRevenue(stats);
    final projected = projectedMonthRevenue(stats, DateTime.now());
    final lastMonth = months.length >= 2 ? months[months.length - 2] : 0.0;
    final projectedVsLast = growthPercent(lastMonth, projected);
    final arpa = stats.activeSubscriptions > 0
        ? stats.mrr / stats.activeSubscriptions
        : 0.0;

    final tiles = [
      _MetricTile(
        icon: Icons.event_repeat_rounded,
        color: AppUIConstants.primary,
        title: 'ARR',
        value: '₹${formatCompact(stats.mrr * 12)}',
        subtitle: 'Net MRR × 12',
      ),
      _MetricTile(
        icon: Icons.person_outline_rounded,
        color: AppUIConstants.accent,
        title: 'Avg MRR / owner',
        value: '₹${formatCompact(arpa)}',
        subtitle: '${stats.activeSubscriptions} active owners',
      ),
      _MetricTile(
        icon: Icons.swap_horiz_rounded,
        color: AppUIConstants.success,
        title: 'Trial → paid',
        value: '${stats.conversionRate.toStringAsFixed(0)}%',
        subtitle:
            '${stats.paidLibraries} paid • ${stats.freeTrialLibraries} on trial',
      ),
      _MetricTile(
        icon: Icons.flag_rounded,
        color: projectedVsLast >= 0
            ? AppUIConstants.success
            : AppUIConstants.warning,
        title: 'Projected this month',
        value: '₹${formatCompact(projected)}',
        subtitle:
            '${projectedVsLast >= 0 ? '+' : ''}${projectedVsLast.toStringAsFixed(0)}% vs last month at this pace',
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.55,
      children: tiles,
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppUIConstants.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 9,
                    color: AppUIConstants.textTertiary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

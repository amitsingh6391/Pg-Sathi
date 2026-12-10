import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';

/// Active / churned / new / growth cards.
class RevenueSubscriberStats extends StatelessWidget {
  const RevenueSubscriberStats({
    super.key,
    required this.stats,
    this.onChurnedTap,
  });

  final RevenueStats stats;

  /// Opens the list behind the churned count.
  final VoidCallback? onChurnedTap;

  @override
  Widget build(BuildContext context) {
    final growth = stats.subscriptionGrowthPercent;
    final isPositiveGrowth = growth >= 0;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _StatCard(
                'Active Now',
                '${stats.activeSubscriptions}',
                'Subscription valid today',
                Icons.verified_rounded,
                AppUIConstants.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                'Churned',
                '${stats.churnedLibraries}',
                'Expired / cancelled',
                Icons.cancel_rounded,
                AppUIConstants.error,
                onTap: onChurnedTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatCard(
                'This Month',
                '${stats.thisMonthSubscriptions}',
                'New paying owners',
                Icons.calendar_month_rounded,
                AppUIConstants.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatCard(
                'Growth',
                '${isPositiveGrowth ? '+' : ''}${growth.toStringAsFixed(0)}%',
                'vs last month (${stats.lastMonthSubscriptions} new, month-to-date)',
                isPositiveGrowth
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
                isPositiveGrowth
                    ? AppUIConstants.success
                    : AppUIConstants.error,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
    this.title,
    this.value,
    this.subtitle,
    this.icon,
    this.color, {
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppUIConstants.textSecondary,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppUIConstants.textTertiary,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right_rounded,
              color: AppUIConstants.textTertiary,
            ),
        ],
      ),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: card,
    );
  }
}

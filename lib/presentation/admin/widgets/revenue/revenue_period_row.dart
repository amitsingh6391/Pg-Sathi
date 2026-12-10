import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// Today / this week / this month revenue tiles.
class RevenuePeriodRow extends StatelessWidget {
  const RevenuePeriodRow({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _RevenueTile(
            'Today',
            stats.combinedTodayRevenue,
            AppUIConstants.success,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RevenueTile(
            'This Week',
            stats.combinedWeekRevenue,
            AppUIConstants.accent,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _RevenueTile(
            'This Month',
            stats.combinedMonthRevenue,
            AppUIConstants.success,
          ),
        ),
      ],
    );
  }
}

class _RevenueTile extends StatelessWidget {
  const _RevenueTile(this.label, this.amount, this.color);

  final String label;
  final double amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, color: AppUIConstants.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            '₹${formatCompact(amount)}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

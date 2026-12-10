import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_card.dart';
import 'revenue_metrics.dart';

/// Lifetime subscription revenue per plan.
class RevenueByPlanCard extends StatelessWidget {
  const RevenueByPlanCard({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    final plans = [...stats.planWiseBreakdown]
      ..sort((a, b) => b.revenue.compareTo(a.revenue));
    final maxRevenue = plans.isEmpty ? 0.0 : plans.first.revenue;

    return RevenueCard(
      title: 'Revenue by Plan',
      subtitle: 'Lifetime subscription revenue and payments per plan',
      child: plans.isEmpty
          ? const _EmptyText('No plan data')
          : Column(
              children: [
                for (final plan in plans)
                  _BarRow(
                    label: plan.planName,
                    detail: '${plan.subscriptionCount} payments',
                    value: '₹${formatCompact(plan.revenue)}',
                    fraction: maxRevenue > 0 ? plan.revenue / maxRevenue : 0,
                    color: AppUIConstants.primary,
                  ),
              ],
            ),
    );
  }
}

/// Active owners grouped by the seat size they subscribed for.
class OwnersBySeatSizeCard extends StatelessWidget {
  const OwnersBySeatSizeCard({super.key, required this.stats});

  final RevenueStats stats;

  @override
  Widget build(BuildContext context) {
    final slabs = [...stats.seatSlabBreakdown]
      ..sort((a, b) => a.minSeats.compareTo(b.minSeats));
    final maxCount = slabs.fold<int>(
      0,
      (max, s) => s.libraryCount > max ? s.libraryCount : max,
    );

    return RevenueCard(
      title: 'Active Owners by Seat Size',
      subtitle: 'Currently paying owners and what they pay per cycle',
      child: slabs.isEmpty
          ? const _EmptyText('No active subscriptions')
          : Column(
              children: [
                for (final slab in slabs)
                  _BarRow(
                    label: '${slab.slabLabel} seats',
                    detail: '${slab.libraryCount} owners',
                    value: '₹${formatCompact(slab.revenue)}',
                    fraction: maxCount > 0 ? slab.libraryCount / maxCount : 0,
                    color: AppUIConstants.accent,
                  ),
              ],
            ),
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow({
    required this.label,
    required this.detail,
    required this.value,
    required this.fraction,
    required this.color,
  });

  final String label;
  final String detail;
  final String value;
  final double fraction;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                detail,
                style: TextStyle(
                  fontSize: 11,
                  color: AppUIConstants.textTertiary,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: fraction.clamp(0.0, 1.0),
              minHeight: 6,
              color: color,
              backgroundColor: color.withValues(alpha: 0.1),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyText extends StatelessWidget {
  const _EmptyText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(text, style: TextStyle(color: AppUIConstants.textSecondary)),
    );
  }
}

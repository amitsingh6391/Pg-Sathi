import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// Bottom-of-screen summary of key ratios.
class RevenueSummaryCard extends StatelessWidget {
  const RevenueSummaryCard({
    super.key,
    required this.stats,
    required this.totalPayments,
  });

  final RevenueStats stats;
  final int totalPayments;

  @override
  Widget build(BuildContext context) {
    // Calculate key insights
    final avgRevenuePerLibrary = stats.paidLibraries > 0
        ? stats.lifetimeRevenue / stats.paidLibraries
        : 0.0;
    final retentionRate = stats.paidLibraries > 0
        ? (stats.activeSubscriptions / stats.paidLibraries) * 100
        : 0.0;
    final revenueGrowth = monthlyRevenueGrowth(stats);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppUIConstants.primary.withValues(alpha: 0.05),
            AppUIConstants.accent.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.insights_rounded,
                size: 18,
                color: AppUIConstants.primary,
              ),
              const SizedBox(width: 8),
              const Text(
                'Summary Insights',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InsightRow(
            'Avg Revenue / Owner',
            '₹${formatCompact(avgRevenuePerLibrary)}',
            'Lifetime value per paying owner',
          ),
          const Divider(height: 20),
          _InsightRow(
            'Retention Rate',
            '${retentionRate.toStringAsFixed(0)}%',
            '${stats.activeSubscriptions} of ${stats.paidLibraries} still active',
          ),
          const Divider(height: 20),
          _InsightRow(
            'Revenue Growth',
            '${revenueGrowth >= 0 ? '+' : ''}${revenueGrowth.toStringAsFixed(1)}%',
            'This month so far vs last month',
            valueColor: revenueGrowth >= 0
                ? AppUIConstants.success
                : AppUIConstants.error,
          ),
          const Divider(height: 20),
          _InsightRow(
            'Total Transactions',
            '$totalPayments',
            'All time payment records',
          ),
        ],
      ),
    );
  }
}

class _InsightRow extends StatelessWidget {
  const _InsightRow(
    this.label,
    this.value,
    this.description, {
    this.valueColor,
  });

  final String label;
  final String value;
  final String description;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 10,
                  color: AppUIConstants.textTertiary,
                ),
              ),
            ],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: valueColor ?? AppUIConstants.textPrimary,
          ),
        ),
      ],
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/revenue_stats.dart';
import '../../../core/app_ui_constants.dart';
import 'revenue_metrics.dart';

/// MRR and average payment insights.
class RevenueInsightsCard extends StatelessWidget {
  const RevenueInsightsCard({
    super.key,
    required this.stats,
    required this.avgPayment,
  });

  final RevenueStats stats;
  final double avgPayment;

  @override
  Widget build(BuildContext context) {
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
          const Text(
            'Insights',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _InsightItem(
                  'Net MRR',
                  '₹${formatCompact(stats.mrr)}',
                  'Billed today',
                  Icons.autorenew_rounded,
                  AppUIConstants.accent,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _InsightItem(
                  'List MRR',
                  '₹${formatCompact(stats.listPriceMrr)}',
                  'At renewal price',
                  Icons.trending_up_rounded,
                  AppUIConstants.primary,
                ),
              ),
              const _VerticalDivider(),
              Expanded(
                child: _InsightItem(
                  'Avg Payment',
                  '₹${formatCompact(avgPayment)}',
                  'Per transaction',
                  Icons.payments_rounded,
                  AppUIConstants.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InsightItem extends StatelessWidget {
  const _InsightItem(
    this.title,
    this.value,
    this.subtitle,
    this.icon,
    this.color,
  );

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          title,
          style: TextStyle(fontSize: 10, color: AppUIConstants.textSecondary),
        ),
        Text(
          subtitle,
          style: TextStyle(fontSize: 9, color: AppUIConstants.textTertiary),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  const _VerticalDivider();

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 50, color: AppUIConstants.divider);
}

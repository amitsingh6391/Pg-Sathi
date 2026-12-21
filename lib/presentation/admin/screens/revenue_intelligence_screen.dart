import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/admin_analytics_cubit.dart';
import '../cubit/admin_revenue_cubit.dart';
import '../utils/revenue_export_action.dart';
import '../widgets/admin_whatsapp_revenue_section.dart';
import '../widgets/revenue/renewals/renewals_section.dart';
import '../widgets/revenue/revenue_breakdown_cards.dart';
import '../widgets/revenue/revenue_day_chart.dart';
import '../widgets/revenue/revenue_growth_chart.dart';
import '../widgets/revenue/revenue_growth_trend_chart.dart';
import '../widgets/revenue/revenue_hero_card.dart';
import '../widgets/revenue/revenue_insights_card.dart';
import '../widgets/revenue/revenue_key_metrics.dart';
import '../widgets/revenue/revenue_loading_skeleton.dart';
import '../widgets/revenue/revenue_mix_chart.dart';
import '../widgets/revenue/revenue_monthly_chart.dart';
import '../widgets/revenue/revenue_period_row.dart';
import '../widgets/revenue/revenue_range_selector.dart';
import '../widgets/revenue/revenue_stat_cards.dart';
import '../widgets/revenue/revenue_summary_card.dart';
import 'admin_library_analytics_screen.dart';

/// Revenue Analytics: headline numbers, trends, subscriber health and renewals.
class RevenueIntelligenceScreen extends StatelessWidget {
  const RevenueIntelligenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUIConstants.background,
      appBar: AppBar(
        title: const Text('Revenue Analytics'),
        backgroundColor: AppUIConstants.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          BlocBuilder<AdminRevenueCubit, AdminRevenueState>(
            buildWhen: (a, b) => a.hasData != b.hasData,
            builder: (context, state) => IconButton(
              tooltip: 'Export to Excel',
              icon: const Icon(Icons.ios_share_rounded),
              onPressed: state.hasData
                  ? () => shareRevenueReport(
                      context,
                      context.read<AdminRevenueCubit>().state,
                    )
                  : null,
            ),
          ),
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<AdminRevenueCubit>().load(),
          ),
        ],
      ),
      body: BlocBuilder<AdminRevenueCubit, AdminRevenueState>(
        builder: (context, state) {
          // Keep showing the last good data while a refresh is in flight.
          if (!state.hasData && state.hasError) {
            return _ErrorView(
              message: state.errorMessage,
              onRetry: () => context.read<AdminRevenueCubit>().load(),
            );
          }
          if (!state.hasData) return const RevenueLoadingSkeleton();

          return RefreshIndicator(
            onRefresh: () => context.read<AdminRevenueCubit>().load(),
            child: _RevenueContent(state: state),
          );
        },
      ),
    );
  }
}

class _RevenueContent extends StatelessWidget {
  const _RevenueContent({required this.state});

  final AdminRevenueState state;

  @override
  Widget build(BuildContext context) {
    final stats = state.stats;
    final months = state.range.months;
    final totalPayments = stats.planWiseBreakdown.fold<int>(
      0,
      (sum, plan) => sum + plan.subscriptionCount,
    );
    final avgPayment = totalPayments > 0
        ? stats.lifetimeRevenue / totalPayments
        : 0.0;

    final sections = <Widget>[
      RevenueHeroCard(stats: stats),
      RevenuePeriodRow(stats: stats),
      RevenueInsightsCard(stats: stats, avgPayment: avgPayment),
      Align(
        alignment: Alignment.centerRight,
        child: RevenueRangeSelector(
          selected: state.range,
          onChanged: context.read<AdminRevenueCubit>().setRange,
        ),
      ),
      RevenueMonthlyChart(stats: stats, months: months),
      RevenueDayChart(stats: stats),
      RevenueSubscriberStats(
        stats: stats,
        onChurnedTap: () => _openExpiredLibraries(context),
      ),
      RevenueGrowthChart(stats: stats, months: months),
      RevenueSummaryCard(stats: stats, totalPayments: totalPayments),
      // Deeper analytics
      if (state.renewalsFailed)
        const _RenewalsUnavailable()
      else
        RevenueRenewalsSection(
          upcoming: state.upcomingRenewals,
          lapsed: state.lapsedRenewals,
        ),
      RevenueKeyMetrics(stats: stats),
      RevenueGrowthTrendChart(stats: stats, months: months),
      RevenueMixChart(stats: stats),
      RevenueByPlanCard(stats: stats),
      OwnersBySeatSizeCard(stats: stats),
      AdminWhatsAppCreditPurchasersCard(stats: stats.whatsAppRevenue),
    ];

    return ListView.separated(
      // Required so pull-to-refresh works even when content is short.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 16),
      itemBuilder: (_, i) => sections[i],
    );
  }

  /// Opens the Libraries screen already filtered to expired subscriptions.
  void _openExpiredLibraries(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<AdminAnalyticsCubit>()..filterByExpirationDays(-1),
          child: const AdminLibraryAnalyticsScreen(),
        ),
      ),
    );
  }
}

class _RenewalsUnavailable extends StatelessWidget {
  const _RenewalsUnavailable();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppUIConstants.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Renewals could not be loaded. Pull down to retry.',
              style: TextStyle(color: AppUIConstants.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline_rounded, size: 48, color: AppUIConstants.error),
            const SizedBox(height: 12),
            Text(
              message ?? 'Failed to load revenue data',
              textAlign: TextAlign.center,
              style: AppUIConstants.bodyMd,
            ),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

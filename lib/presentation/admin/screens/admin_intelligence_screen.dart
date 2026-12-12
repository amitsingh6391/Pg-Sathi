import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection_container.dart';
import '../../auth/screens/phone_auth_screen.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/admin_analytics_cubit.dart';
import '../cubit/admin_cubit.dart';
import '../cubit/admin_revenue_cubit.dart';
import '../cubit/withdrawal_approval_cubit.dart';
import '../widgets/admin_widgets.dart';
import 'admin_broadcast_screen.dart';
import 'admin_feature_analytics_screen.dart';
import 'admin_invoices_screen.dart';
import 'admin_library_analytics_screen.dart';
import 'admin_owners_details_screen.dart';
import 'admin_promo_management_screen.dart';
import 'admin_students_analytics_screen.dart';
import 'admin_subscriptions_screen.dart';
import 'admin_withdrawal_approvals_screen.dart';
import 'coupon_management_screen.dart';
import 'revenue_intelligence_screen.dart';

/// Admin dashboard: growth, hourly activity, quick actions, more tools and
/// recent PGs. Same layout as the library manager admin dashboard.
class AdminIntelligenceScreen extends StatelessWidget {
  const AdminIntelligenceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AdminCubit>()..loadDashboard()),
        BlocProvider(create: (_) => sl<AdminAnalyticsCubit>()..loadAnalytics()),
      ],
      child: const _AdminDashboardView(),
    );
  }
}

class _AdminDashboardView extends StatelessWidget {
  const _AdminDashboardView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUIConstants.background,
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        backgroundColor: AppUIConstants.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () => _refresh(context),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            onPressed: () => _showLogoutDialog(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context),
        child: _buildBody(context),
      ),
    );
  }

  Future<void> _refresh(BuildContext context) async {
    await Future.wait([
      context.read<AdminCubit>().loadDashboard(),
      context.read<AdminAnalyticsCubit>().loadAnalytics(),
    ]);
  }

  Widget _buildBody(BuildContext context) {
    return BlocBuilder<AdminAnalyticsCubit, AdminAnalyticsState>(
      builder: (context, analyticsState) {
        return BlocBuilder<AdminCubit, AdminState>(
          builder: (context, adminState) {
            if (analyticsState.isLoading || adminState.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (analyticsState.hasError) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline_rounded,
                      size: 48,
                      color: AppUIConstants.error,
                    ),
                    const SizedBox(height: 16),
                    Text(analyticsState.errorMessage ?? 'Failed to load'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => _refresh(context),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                AdminLibraryGrowth(stats: analyticsState.dashboardStats),
                const SizedBox(height: 16),

                AdminHourlyActivity(activity: analyticsState.userActivityStats),
                const SizedBox(height: 16),

                _buildSectionHeader('More Tools'),
                const SizedBox(height: 12),
                _buildMoreToolsGrid(context),

                AdminRecentLibraries(
                  libraries: analyticsState.librarySummaries,
                  onViewAll: () => _navigateToLibraries(context),
                ),
                const SizedBox(height: 16),

                _buildSectionHeader('Quick Actions'),
                const SizedBox(height: 12),
                _buildQuickActionsGrid(context),
                const SizedBox(height: 32),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
    );
  }

  /// Quick Actions: people and payout operations.
  Widget _buildQuickActionsGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.95,
      children: [
        _ActionTile(
          icon: Icons.account_balance_wallet_rounded,
          label: 'Withdraw',
          color: AppUIConstants.error,
          onTap: () => _navigateTo(
            context,
            BlocProvider(
              create: (_) => sl<WithdrawalApprovalCubit>()..load(),
              child: const AdminWithdrawalApprovalsScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.badge_rounded,
          label: 'Owners',
          color: AppUIConstants.success,
          onTap: () => _navigateTo(context, const AdminOwnersDetailsScreen()),
        ),
        _ActionTile(
          icon: Icons.people_alt_rounded,
          label: 'Residents',
          color: AppUIConstants.accent,
          onTap: () => _navigateTo(
            context,
            BlocProvider.value(
              value: context.read<AdminAnalyticsCubit>(),
              child: const AdminStudentsAnalyticsScreen(),
            ),
          ),
        ),
      ],
    );
  }

  /// More Tools: money / billing on the top row, marketing + ops below.
  Widget _buildMoreToolsGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: [
        _ActionTile(
          icon: Icons.subscriptions_rounded,
          label: 'Subs',
          color: AppUIConstants.primary,
          onTap: () => _navigateTo(
            context,
            BlocProvider.value(
              value: context.read<AdminCubit>(),
              child: const AdminSubscriptionsScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.receipt_long_rounded,
          label: 'Invoices',
          color: AppUIConstants.warning,
          onTap: () => _navigateTo(
            context,
            BlocProvider.value(
              value: context.read<AdminAnalyticsCubit>(),
              child: const AdminInvoicesScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.bar_chart_rounded,
          label: 'Revenue',
          color: AppUIConstants.primary,
          onTap: () => _navigateTo(
            context,
            BlocProvider(
              create: (_) => sl<AdminRevenueCubit>()..load(),
              child: const RevenueIntelligenceScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.discount_rounded,
          label: 'Coupons',
          color: AppUIConstants.accent,
          onTap: () => _navigateTo(
            context,
            BlocProvider.value(
              value: context.read<AdminCubit>(),
              child: const CouponManagementScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.local_offer_rounded,
          label: 'Promos',
          color: AppUIConstants.warning,
          onTap: () => _navigateTo(context, const AdminPromoManagementScreen()),
        ),
        _ActionTile(
          icon: Icons.campaign_rounded,
          label: 'Broadcast',
          color: AppUIConstants.warning,
          onTap: () => _navigateTo(
            context,
            BlocProvider.value(
              value: context.read<AdminAnalyticsCubit>(),
              child: const AdminBroadcastScreen(),
            ),
          ),
        ),
        _ActionTile(
          icon: Icons.analytics_rounded,
          label: 'Features',
          color: AppUIConstants.secondary,
          onTap: () => _navigateTo(context, const AdminFeatureAnalyticsScreen()),
        ),
      ],
    );
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  void _navigateToLibraries(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AdminAnalyticsCubit>(),
          child: const AdminLibraryAnalyticsScreen(),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              FirebaseAuth.instance.signOut();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const PhoneAuthScreen()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppUIConstants.error,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppUIConstants.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppUIConstants.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

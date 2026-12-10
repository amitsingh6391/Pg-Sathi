import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/core/usecase.dart';
import '../../../domain/entities/revenue_stats.dart';
import '../../../domain/usecases/admin_intelligence/get_failed_renewals.dart';
import '../../../domain/usecases/admin_intelligence/get_revenue_stats.dart';
import '../../../domain/usecases/admin_intelligence/get_upcoming_renewals.dart';

part 'admin_revenue_state.dart';

/// Loads everything the admin Revenue Analytics screen needs, independently of
/// the churn, alerts and actions data on the intelligence dashboard.
class AdminRevenueCubit extends Cubit<AdminRevenueState> {
  AdminRevenueCubit({
    required this.getRevenueStats,
    required this.getUpcomingRenewals,
    required this.getFailedRenewals,
  }) : super(const AdminRevenueState());

  final GetRevenueStats getRevenueStats;
  final GetUpcomingRenewals getUpcomingRenewals;
  final GetFailedRenewals getFailedRenewals;

  /// Revenue is required; a renewals failure only hides the renewals section.
  Future<void> load() async {
    emit(state.copyWith(status: AdminRevenueStatus.loading));

    final results = await Future.wait([
      getRevenueStats(NoParams()),
      getUpcomingRenewals(NoParams()),
      getFailedRenewals(NoParams()),
    ]);

    final revenue = results[0].fold((f) => f.message, (r) => r as RevenueStats);
    if (revenue is! RevenueStats) {
      emit(
        state.copyWith(
          status: AdminRevenueStatus.error,
          errorMessage: revenue as String?,
        ),
      );
      return;
    }

    final upcoming = results[1].fold((_) => null, (r) => r as UpcomingRenewals);
    final lapsed = results[2].fold(
      (_) => null,
      (r) => r as List<FailedRenewal>,
    );

    emit(
      state.copyWith(
        status: AdminRevenueStatus.loaded,
        stats: revenue,
        upcomingRenewals: upcoming ?? const UpcomingRenewals.empty(),
        lapsedRenewals: lapsed ?? const [],
        renewalsFailed: upcoming == null || lapsed == null,
      ),
    );
  }

  void setRange(RevenueRange range) => emit(state.copyWith(range: range));
}

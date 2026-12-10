part of 'admin_revenue_cubit.dart';

enum AdminRevenueStatus { initial, loading, loaded, error }

/// How many recent months the monthly charts cover.
enum RevenueRange {
  threeMonths(3, '3M'),
  sixMonths(6, '6M'),
  twelveMonths(12, '12M');

  const RevenueRange(this.months, this.label);

  final int months;
  final String label;
}

class AdminRevenueState extends Equatable {
  const AdminRevenueState({
    this.status = AdminRevenueStatus.initial,
    this.stats = const RevenueStats.empty(),
    this.upcomingRenewals = const UpcomingRenewals.empty(),
    this.lapsedRenewals = const [],
    this.renewalsFailed = false,
    this.range = RevenueRange.twelveMonths,
    this.errorMessage,
  });

  final AdminRevenueStatus status;
  final RevenueStats stats;
  final UpcomingRenewals upcomingRenewals;
  final List<FailedRenewal> lapsedRenewals;
  final bool renewalsFailed;
  final RevenueRange range;
  final String? errorMessage;

  bool get hasData => stats.generatedAt != null;
  bool get isLoading => status == AdminRevenueStatus.loading;
  bool get hasError => status == AdminRevenueStatus.error;

  AdminRevenueState copyWith({
    AdminRevenueStatus? status,
    RevenueStats? stats,
    UpcomingRenewals? upcomingRenewals,
    List<FailedRenewal>? lapsedRenewals,
    bool? renewalsFailed,
    RevenueRange? range,
    String? errorMessage,
  }) {
    return AdminRevenueState(
      status: status ?? this.status,
      stats: stats ?? this.stats,
      upcomingRenewals: upcomingRenewals ?? this.upcomingRenewals,
      lapsedRenewals: lapsedRenewals ?? this.lapsedRenewals,
      renewalsFailed: renewalsFailed ?? this.renewalsFailed,
      range: range ?? this.range,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    stats,
    upcomingRenewals,
    lapsedRenewals,
    renewalsFailed,
    range,
    errorMessage,
  ];
}

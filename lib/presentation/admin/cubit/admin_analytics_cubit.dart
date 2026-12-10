import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/core/usecase.dart';
import '../../../domain/entities/admin_dashboard_stats.dart';
import '../../../domain/entities/library_summary.dart';
import '../../../domain/entities/owner_interest.dart';
import '../../../domain/entities/user_activity_stats.dart';
import '../../../domain/usecases/get_admin_dashboard_data.dart';
import '../../../domain/usecases/get_admin_library_summaries.dart';
import '../../../domain/usecases/get_admin_user_activity.dart';
import '../../../domain/usecases/send_admin_broadcast_notification.dart';
import '../../../domain/usecases/set_owner_interest.dart';

part 'admin_analytics_state.dart';

/// Cubit for managing admin analytics dashboard state.
/// Handles platform-wide statistics and analytics.
class AdminAnalyticsCubit extends Cubit<AdminAnalyticsState> {
  AdminAnalyticsCubit({
    required this.getAdminDashboardData,
    required this.getAdminLibrarySummaries,
    required this.getAdminUserActivity,
    required this.sendAdminBroadcastNotification,
    required this.setOwnerInterest,
  }) : super(const AdminAnalyticsState());

  final GetAdminDashboardData getAdminDashboardData;
  final GetAdminLibrarySummaries getAdminLibrarySummaries;
  final GetAdminUserActivity getAdminUserActivity;
  final SendAdminBroadcastNotification sendAdminBroadcastNotification;
  final SetOwnerInterest setOwnerInterest;

  /// Loads all analytics data in parallel.
  /// Dashboard stats + library summaries share a single optimized read,
  /// while user activity runs concurrently.
  Future<void> loadAnalytics() async {
    emit(state.copyWith(status: AdminAnalyticsStatus.loading));

    final results = await Future.wait([
      getAdminDashboardData(const NoParams()),
      getAdminUserActivity(const NoParams()),
    ]);

    final dashboardResult = results[0] as dynamic;
    final activityResult = results[1] as dynamic;

    String? errorMessage;

    dashboardResult.fold(
      (failure) =>
          errorMessage = failure.message ?? 'Failed to load dashboard data',
      (data) {
        emit(
          state.copyWith(
            dashboardStats: data.stats,
            librarySummaries: data.librarySummaries,
          ),
        );
      },
    );

    UserActivityStats? userActivity;
    activityResult.fold(
      (failure) =>
          errorMessage ??= failure.message ?? 'Failed to load user activity',
      (data) => userActivity = data as UserActivityStats,
    );

    if (errorMessage != null &&
        state.dashboardStats == const AdminDashboardStats.empty()) {
      emit(
        state.copyWith(
          status: AdminAnalyticsStatus.error,
          errorMessage: errorMessage,
        ),
      );
    } else {
      emit(
        state.copyWith(
          status: AdminAnalyticsStatus.loaded,
          userActivityStats: userActivity ?? const UserActivityStats.empty(),
          errorMessage: null,
        ),
      );
    }
  }

  /// Full library list for screens that search or pick from every library.
  /// Dashboard loads only the most recent libraries.
  Future<void> loadLibrarySummaries() async {
    final result = await getAdminLibrarySummaries(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (summaries) => emit(state.copyWith(librarySummaries: summaries)),
    );
  }

  /// Sends broadcast notification.
  Future<void> sendBroadcast({
    required String title,
    required String body,
    required BroadcastAudience audience,
    List<String>? libraryIds,
  }) async {
    emit(state.copyWith(isSendingNotification: true));

    final result = await sendAdminBroadcastNotification(
      SendAdminBroadcastParams(
        title: title,
        body: body,
        audience: audience,
        libraryIds: libraryIds,
      ),
    );

    result.fold(
      (failure) => emit(
        state.copyWith(
          isSendingNotification: false,
          notificationError: failure.message ?? 'Failed to send notification',
        ),
      ),
      (count) => emit(
        state.copyWith(
          isSendingNotification: false,
          lastNotificationCount: count,
          notificationError: null,
        ),
      ),
    );
  }

  /// Clears notification status.
  void clearNotificationStatus() {
    emit(state.copyWith(lastNotificationCount: null, notificationError: null));
  }

  /// Filters library summaries by search query.
  void filterLibraries(String query) {
    emit(state.copyWith(librarySearchQuery: query));
  }

  void filterByOwnerInterest(OwnerInterestFilter filter) {
    emit(state.copyWith(ownerInterestFilter: filter));
  }

  /// Marks every library of [ownerId] with [interest]. Updates the list
  /// immediately and restores it when the save fails.
  Future<void> updateOwnerInterest(
    String ownerId,
    OwnerInterest? interest,
  ) async {
    final previous = state.librarySummaries;
    emit(
      state.copyWith(
        librarySummaries: [
          for (final library in previous)
            if (library.ownerId == ownerId)
              library.copyWith(
                ownerInterest: interest,
                clearOwnerInterest: interest == null,
              )
            else
              library,
        ],
      ),
    );

    final result = await setOwnerInterest(
      SetOwnerInterestParams(ownerId: ownerId, interest: interest),
    );
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          librarySummaries: previous,
          errorMessage: failure.message,
        ),
      ),
      (_) {},
    );
  }

  /// Clears library filter.
  void clearLibraryFilter() {
    emit(state.copyWith(librarySearchQuery: '', expirationDaysFilter: null));
  }

  /// Filters libraries by expiration days.
  /// Set to null to clear the filter.
  void filterByExpirationDays(int? days) {
    if (days == null) {
      emit(state.copyWith(clearExpirationFilter: true));
    } else {
      emit(state.copyWith(expirationDaysFilter: days));
    }
  }
}

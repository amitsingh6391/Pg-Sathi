import 'package:dartz/dartz.dart';

import '../core/core.dart';
import '../entities/library_summary.dart';
import '../repositories/admin_analytics_repository.dart';

/// Loads every library summary. Heavier than [GetAdminDashboardData], so
/// only screens that need the full list call it.
class GetAdminLibrarySummaries
    implements UseCase<List<LibrarySummary>, NoParams> {
  const GetAdminLibrarySummaries({required this.repository});

  final AdminAnalyticsRepository repository;

  @override
  Future<Either<Failure, List<LibrarySummary>>> call(NoParams params) {
    return repository.getLibrarySummaries();
  }
}

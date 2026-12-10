import 'package:dartz/dartz.dart';

import '../../core/core.dart';
import '../../entities/revenue_stats.dart';
import '../../repositories/admin_intelligence_repository.dart';

/// Owners whose current subscription ends within the next 30 days.
class GetUpcomingRenewals implements UseCase<UpcomingRenewals, NoParams> {
  const GetUpcomingRenewals({required this.repository});

  final AdminIntelligenceRepository repository;

  @override
  Future<Either<Failure, UpcomingRenewals>> call(NoParams params) {
    return repository.getUpcomingRenewals();
  }
}

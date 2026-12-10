import 'package:dartz/dartz.dart';

import '../../core/core.dart';
import '../../entities/revenue_stats.dart';
import '../../repositories/admin_intelligence_repository.dart';

/// Owners whose subscription lapsed and who have not renewed since.
class GetFailedRenewals implements UseCase<List<FailedRenewal>, NoParams> {
  const GetFailedRenewals({required this.repository});

  final AdminIntelligenceRepository repository;

  @override
  Future<Either<Failure, List<FailedRenewal>>> call(NoParams params) {
    return repository.getFailedRenewals();
  }
}

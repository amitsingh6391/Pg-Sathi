import 'package:equatable/equatable.dart';

import '../../../domain/core/failure.dart';
import '../../../domain/entities/library.dart';
import '../../../domain/entities/library_stats.dart';
import 'bed_availability.dart';

/// State for library details cubit.
class LibraryDetailsState extends Equatable {
  const LibraryDetailsState({
    this.status = LibraryDetailsStatus.initial,
    this.library,
    this.stats,
    this.failure,
    this.hasActiveMembership = false,
    this.beds = const [],
  });

  final LibraryDetailsStatus status;
  final Library? library;
  final LibraryStats? stats;
  final Failure? failure;

  /// Whether the student already has an active membership in this library.
  final bool hasActiveMembership;

  /// Active beds of the PG, each with its room and monthly rent.
  final List<BedOption> beds;

  bool get isLoading => status == LibraryDetailsStatus.loading;
  bool get isLoaded => status == LibraryDetailsStatus.loaded;
  bool get isError => status == LibraryDetailsStatus.error;

  LibraryDetailsState copyWith({
    LibraryDetailsStatus? status,
    Library? library,
    LibraryStats? stats,
    Failure? failure,
    bool? hasActiveMembership,
    List<BedOption>? beds,
    bool clearFailure = false,
  }) {
    return LibraryDetailsState(
      status: status ?? this.status,
      library: library ?? this.library,
      stats: stats ?? this.stats,
      failure: clearFailure ? null : (failure ?? this.failure),
      hasActiveMembership: hasActiveMembership ?? this.hasActiveMembership,
      beds: beds ?? this.beds,
    );
  }

  @override
  List<Object?> get props => [
    status,
    library,
    stats,
    failure,
    hasActiveMembership,
    beds,
  ];
}

/// Status for library details.
enum LibraryDetailsStatus { initial, loading, loaded, error }

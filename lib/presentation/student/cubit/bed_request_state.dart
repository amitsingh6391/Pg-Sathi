import 'package:equatable/equatable.dart';

import '../../../domain/entities/membership.dart';
import 'bed_availability.dart';

enum BedRequestStatus { loading, ready, submitting, submitted, error }

class BedRequestState extends Equatable {
  const BedRequestState({
    this.status = BedRequestStatus.loading,
    this.beds = const [],
    this.occupied = const [],
    this.selectedBedId,
    this.months = 1,
    this.startDate,
    this.existingRequest,
    this.errorMessage,
  });

  final BedRequestStatus status;

  /// Every active bed of the PG, with its room.
  final List<BedOption> beds;

  /// Active/reserved stays used to work out which beds are free.
  final List<Membership> occupied;
  final String? selectedBedId;
  final int months;
  final DateTime? startDate;

  /// Resident's open request at this PG (blocks a duplicate request).
  final Membership? existingRequest;
  final String? errorMessage;

  BedOption? get selectedBed {
    for (final bed in beds) {
      if (bed.bedId == selectedBedId) return bed;
    }
    return null;
  }

  /// Beds of the PG that can be booked right now.
  List<BedOption> get freeBeds {
    final taken = BedAvailability.takenBedIds(occupied);
    return [
      for (final bed in beds)
        if (BedAvailability.isFree(bed, taken)) bed,
    ];
  }

  /// Estimated rent for the chosen bed and stay length.
  double? get estimatedRent {
    final bed = selectedBed;
    return bed == null ? null : bed.monthlyRent * months;
  }

  bool get canSubmit => selectedBed != null && startDate != null;

  BedRequestState copyWith({
    BedRequestStatus? status,
    List<BedOption>? beds,
    List<Membership>? occupied,
    String? selectedBedId,
    bool clearSelectedBed = false,
    int? months,
    DateTime? startDate,
    Membership? existingRequest,
    String? errorMessage,
    bool clearError = false,
  }) {
    return BedRequestState(
      status: status ?? this.status,
      beds: beds ?? this.beds,
      occupied: occupied ?? this.occupied,
      selectedBedId: clearSelectedBed
          ? null
          : (selectedBedId ?? this.selectedBedId),
      months: months ?? this.months,
      startDate: startDate ?? this.startDate,
      existingRequest: existingRequest ?? this.existingRequest,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    beds,
    occupied,
    selectedBedId,
    months,
    startDate,
    existingRequest,
    errorMessage,
  ];
}

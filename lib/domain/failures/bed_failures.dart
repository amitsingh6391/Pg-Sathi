import '../core/failure.dart';

/// Failures related to bed occupancy and assignment.
class BedNotFoundFailure extends Failure {
  const BedNotFoundFailure({String? message})
    : super(message: message ?? 'Bed not found');
}

class BedAlreadyOccupiedFailure extends Failure {
  const BedAlreadyOccupiedFailure({String? message})
    : super(message: message ?? 'Bed is already occupied');
}

class BedNotAvailableFailure extends Failure {
  const BedNotAvailableFailure({String? message})
    : super(message: message ?? 'Bed is not available');
}

class BedAlreadyAssignedToUserFailure extends Failure {
  const BedAlreadyAssignedToUserFailure({String? message})
    : super(message: message ?? 'User already has a bed assigned');
}

class NoAvailableBedsFailure extends Failure {
  const NoAvailableBedsFailure({String? message})
    : super(message: message ?? 'No available beds');
}

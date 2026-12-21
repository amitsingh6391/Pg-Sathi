import '../core/failure.dart';

/// One or more requested room numbers already exist in the PG.
class DuplicateRoomNumbersFailure extends Failure {
  DuplicateRoomNumbersFailure({required this.roomNumbers})
    : super(
        message: roomNumbers.length == 1
            ? 'Room ${roomNumbers.first} already exists in this PG'
            : 'Rooms ${roomNumbers.join(', ')} already exist in this PG',
      );

  final List<String> roomNumbers;

  @override
  List<Object?> get props => [message, roomNumbers];
}

/// The setup input is not usable (for example, no room groups).
class InvalidRoomSetupFailure extends Failure {
  const InvalidRoomSetupFailure({String? message})
    : super(message: message ?? 'Add at least one room group');
}

/// Saving rooms failed. Any rooms written before the failure were removed,
/// unless [partial] is true, in which case the message says what to check.
class RoomSetupSaveFailure extends Failure {
  const RoomSetupSaveFailure({required this.partial, super.message});

  final bool partial;
}

/// The room or bed to change no longer exists (for example, another device
/// deleted it).
class RoomNotFoundFailure extends Failure {
  const RoomNotFoundFailure({String? message})
    : super(message: message ?? 'That room no longer exists');
}

/// A room or bed cannot be changed because a tenant holds it. [bedLabel] names
/// the first bed that is in use.
class RoomInUseFailure extends Failure {
  const RoomInUseFailure({required this.bedLabel, required super.message});

  factory RoomInUseFailure.forBed(String bedLabel) => RoomInUseFailure(
    bedLabel: bedLabel,
    message:
        '$bedLabel has a tenant. Move or end their stay first, then try again.',
  );

  final String bedLabel;

  @override
  List<Object?> get props => [message, bedLabel];
}

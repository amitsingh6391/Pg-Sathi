import 'package:equatable/equatable.dart';

import 'room_group.dart';
import 'room_number_parser.dart';
import 'room_sharing.dart';

/// Form fields of the "Add room group" form.
enum RoomGroupField { roomNumbers, sharingType, customName, bedsPerRoom, rent }

/// Raw values typed into the "Add room group" form.
class RoomGroupDraft extends Equatable {
  const RoomGroupDraft({
    required this.roomNumbersInput,
    this.sharingType,
    this.customName = '',
    this.bedsPerRoomInput = '',
    this.rentInput = '',
  });

  final String roomNumbersInput;
  final RoomSharingType? sharingType;
  final String customName;
  final String bedsPerRoomInput;
  final String rentInput;

  @override
  List<Object?> get props => [
    roomNumbersInput,
    sharingType,
    customName,
    bedsPerRoomInput,
    rentInput,
  ];
}

/// Outcome of validating a draft: either a ready [group] or field errors.
class RoomGroupValidation extends Equatable {
  const RoomGroupValidation({this.group, this.errors = const {}});

  final RoomGroup? group;
  final Map<RoomGroupField, String> errors;

  bool get isValid => group != null && errors.isEmpty;

  @override
  List<Object?> get props => [group, errors];
}

/// Validates a room group draft. Pure logic, so it is unit tested directly.
class RoomGroupValidator {
  const RoomGroupValidator._();

  /// [takenRoomNumbers] are normalised numbers already used by other rooms in
  /// the PG or by other groups in this setup. The group being edited must be
  /// excluded by the caller.
  static RoomGroupValidation validate({
    required RoomGroupDraft draft,
    required String groupId,
    required Set<String> takenRoomNumbers,
  }) {
    final errors = <RoomGroupField, String>{};

    final parsed = RoomNumberParser.parse(draft.roomNumbersInput);
    if (!parsed.isValid) {
      errors[RoomGroupField.roomNumbers] = parsed.errors.first;
    } else {
      final clashes = parsed.roomNumbers
          .where(takenRoomNumbers.contains)
          .toList();
      if (clashes.isNotEmpty) {
        errors[RoomGroupField.roomNumbers] = clashes.length == 1
            ? 'Room ${clashes.first} already exists'
            : 'Rooms ${clashes.join(', ')} already exist';
      }
    }

    final type = draft.sharingType;
    RoomSharing? sharing;
    if (type == null) {
      errors[RoomGroupField.sharingType] = 'Choose a sharing type';
    } else if (type == RoomSharingType.custom) {
      final name = draft.customName.trim();
      final beds = int.tryParse(draft.bedsPerRoomInput.trim());
      if (name.isEmpty) {
        errors[RoomGroupField.customName] = 'Enter a name, e.g. Five Sharing';
      } else if (name.length > RoomSharing.maxCustomNameLength) {
        errors[RoomGroupField.customName] =
            'Keep the name under ${RoomSharing.maxCustomNameLength} characters';
      }
      if (beds == null) {
        errors[RoomGroupField.bedsPerRoom] = 'Enter the number of beds';
      } else if (beds < RoomSharing.minCustomBeds ||
          beds > RoomSharing.maxCustomBeds) {
        errors[RoomGroupField.bedsPerRoom] =
            'Beds per room must be between '
            '${RoomSharing.minCustomBeds} and ${RoomSharing.maxCustomBeds}';
      }
      if (errors.keys.every((k) => k != RoomGroupField.customName) &&
          errors.keys.every((k) => k != RoomGroupField.bedsPerRoom)) {
        sharing = RoomSharing(type: type, bedsPerRoom: beds!, customName: name);
      }
    } else {
      sharing = RoomSharing.standard(type);
    }

    final rent = double.tryParse(draft.rentInput.trim());
    if (rent == null || rent <= 0) {
      errors[RoomGroupField.rent] = 'Enter a rent greater than zero';
    }

    if (errors.isNotEmpty || sharing == null || rent == null) {
      return RoomGroupValidation(errors: errors);
    }

    return RoomGroupValidation(
      group: RoomGroup(
        id: groupId,
        roomNumbers: parsed.roomNumbers,
        sharing: sharing,
        rentPerBed: rent,
      ),
    );
  }
}

import 'package:equatable/equatable.dart';

import 'room_sharing.dart';

/// A set of rooms that share the same sharing type and bed rent.
class RoomGroup extends Equatable {
  const RoomGroup({
    required this.id,
    required this.roomNumbers,
    required this.sharing,
    required this.rentPerBed,
  });

  /// Local id used to edit and delete the group before it is saved.
  final String id;
  final List<String> roomNumbers;
  final RoomSharing sharing;
  final double rentPerBed;

  int get roomCount => roomNumbers.length;
  int get bedCount => roomCount * sharing.bedsPerRoom;

  /// Rent if every bed in the group is occupied (100% occupancy).
  double get potentialMonthlyRent => bedCount * rentPerBed;

  RoomGroup copyWith({
    String? id,
    List<String>? roomNumbers,
    RoomSharing? sharing,
    double? rentPerBed,
  }) {
    return RoomGroup(
      id: id ?? this.id,
      roomNumbers: roomNumbers ?? this.roomNumbers,
      sharing: sharing ?? this.sharing,
      rentPerBed: rentPerBed ?? this.rentPerBed,
    );
  }

  @override
  List<Object?> get props => [id, roomNumbers, sharing, rentPerBed];
}

/// Totals across all room groups shown in the live summary.
class RoomSetupSummary extends Equatable {
  const RoomSetupSummary({
    required this.groupCount,
    required this.roomCount,
    required this.bedCount,
    required this.potentialMonthlyRent,
  });

  factory RoomSetupSummary.fromGroups(List<RoomGroup> groups) {
    return RoomSetupSummary(
      groupCount: groups.length,
      roomCount: groups.fold(0, (sum, g) => sum + g.roomCount),
      bedCount: groups.fold(0, (sum, g) => sum + g.bedCount),
      potentialMonthlyRent: groups.fold(
        0.0,
        (sum, g) => sum + g.potentialMonthlyRent,
      ),
    );
  }

  final int groupCount;
  final int roomCount;
  final int bedCount;
  final double potentialMonthlyRent;

  @override
  List<Object?> get props => [
    groupCount,
    roomCount,
    bedCount,
    potentialMonthlyRent,
  ];
}

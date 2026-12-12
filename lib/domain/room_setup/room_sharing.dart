import 'package:equatable/equatable.dart';

import '../entities/pg_room.dart';

/// Sharing options offered when setting up rooms.
enum RoomSharingType { single, double, triple, quad, custom }

extension RoomSharingTypeX on RoomSharingType {
  /// Fixed bed count for standard sharing. Null for [RoomSharingType.custom],
  /// where the owner enters the count.
  int? get standardBedCount => switch (this) {
    RoomSharingType.single => 1,
    RoomSharingType.double => 2,
    RoomSharingType.triple => 3,
    RoomSharingType.quad => 4,
    RoomSharingType.custom => null,
  };

  String get label => switch (this) {
    RoomSharingType.single => 'Single Sharing',
    RoomSharingType.double => 'Double Sharing',
    RoomSharingType.triple => 'Triple Sharing',
    RoomSharingType.quad => 'Quad Sharing',
    RoomSharingType.custom => 'Custom',
  };

  /// Room type stored on the PgRoom document.
  PgRoomType get roomType => switch (this) {
    RoomSharingType.single => PgRoomType.single,
    RoomSharingType.double => PgRoomType.double,
    RoomSharingType.triple => PgRoomType.triple,
    RoomSharingType.quad => PgRoomType.fourSharing,
    RoomSharingType.custom => PgRoomType.custom,
  };
}

/// Sharing configuration of a room group: type, beds per room and, for custom
/// sharing, the display name (e.g. "Five Sharing").
class RoomSharing extends Equatable {
  const RoomSharing({
    required this.type,
    required this.bedsPerRoom,
    this.customName,
  });

  /// Standard sharing: bed count comes from the type.
  factory RoomSharing.standard(RoomSharingType type) {
    final beds = type.standardBedCount;
    assert(beds != null, 'Use RoomSharing.custom for custom sharing');
    return RoomSharing(type: type, bedsPerRoom: beds ?? 1);
  }

  /// The sharing a saved room was created with, so an edit starts from it.
  factory RoomSharing.ofRoom(PgRoom room) {
    final type = switch (room.roomType) {
      PgRoomType.single => RoomSharingType.single,
      PgRoomType.double => RoomSharingType.double,
      PgRoomType.triple => RoomSharingType.triple,
      PgRoomType.fourSharing => RoomSharingType.quad,
      PgRoomType.custom || PgRoomType.shared => RoomSharingType.custom,
    };
    if (type == RoomSharingType.custom) {
      return RoomSharing(
        type: type,
        bedsPerRoom: room.bedCount,
        customName: room.customSharingName,
      );
    }
    return RoomSharing(type: type, bedsPerRoom: room.bedCount);
  }

  static const int minCustomBeds = 1;
  static const int maxCustomBeds = 20;
  static const int maxCustomNameLength = 30;

  final RoomSharingType type;
  final int bedsPerRoom;
  final String? customName;

  bool get isCustom => type == RoomSharingType.custom;

  /// Label shown in the UI and stored as the sharing display name.
  String get label {
    if (isCustom) {
      final name = customName?.trim() ?? '';
      return name.isEmpty ? 'Custom sharing' : name;
    }
    return type.label;
  }

  @override
  List<Object?> get props => [type, bedsPerRoom, customName];
}

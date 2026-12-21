import 'package:equatable/equatable.dart';

/// Represents a room inside a PG property (one Firestore document per room).
class PgRoom extends Equatable {
  const PgRoom({
    required this.id,
    required this.pgPropertyId,
    required this.roomNumber,
    required this.bedCount,
    this.floor,
    this.roomType = PgRoomType.shared,
    this.customSharingName,
    this.monthlyRentPerBed,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;

  /// Id of the PG (library) this room belongs to.
  final String pgPropertyId;
  final String roomNumber;

  /// Actual number of beds in the room (for custom sharing this is the
  /// owner-entered count, not derived from [roomType]).
  final int bedCount;
  final String? floor;
  final PgRoomType roomType;

  /// Display label for [PgRoomType.custom] rooms, e.g. "Five Sharing".
  final String? customSharingName;

  /// Default rent of the room's beds. Each [PgBed] carries its own rent,
  /// which is the value used for billing.
  final double? monthlyRentPerBed;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get hasValidBedCount => bedCount > 0;

  /// Human readable sharing label, e.g. "Double Sharing" or "Five Sharing".
  String get sharingLabel {
    final custom = customSharingName?.trim();
    if (roomType == PgRoomType.custom && custom != null && custom.isNotEmpty) {
      return custom;
    }
    return roomType.displayName;
  }

  PgRoom copyWith({
    String? id,
    String? pgPropertyId,
    String? roomNumber,
    int? bedCount,
    String? floor,
    PgRoomType? roomType,
    String? customSharingName,
    double? monthlyRentPerBed,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgRoom(
      id: id ?? this.id,
      pgPropertyId: pgPropertyId ?? this.pgPropertyId,
      roomNumber: roomNumber ?? this.roomNumber,
      bedCount: bedCount ?? this.bedCount,
      floor: floor ?? this.floor,
      roomType: roomType ?? this.roomType,
      customSharingName: customSharingName ?? this.customSharingName,
      monthlyRentPerBed: monthlyRentPerBed ?? this.monthlyRentPerBed,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  PgRoom deactivate() => copyWith(isActive: false);
  PgRoom activate() => copyWith(isActive: true);

  @override
  List<Object?> get props => [
    id,
    pgPropertyId,
    roomNumber,
    bedCount,
    floor,
    roomType,
    customSharingName,
    monthlyRentPerBed,
    isActive,
    createdAt,
    updatedAt,
  ];
}

enum PgRoomType { single, double, triple, fourSharing, custom, shared }

extension PgRoomTypeExtension on PgRoomType {
  String get displayName {
    switch (this) {
      case PgRoomType.single:
        return 'Single';
      case PgRoomType.double:
        return 'Double Sharing';
      case PgRoomType.triple:
        return 'Triple Sharing';
      case PgRoomType.fourSharing:
        return 'Four Sharing';
      case PgRoomType.custom:
        return 'Custom Sharing';
      case PgRoomType.shared:
        return 'Shared';
    }
  }
}

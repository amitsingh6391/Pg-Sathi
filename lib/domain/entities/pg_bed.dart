import 'package:equatable/equatable.dart';

/// Represents a bed inside a PG room (one Firestore document per bed).
/// Display label of a bed, e.g. "Room 101 · Bed 2". Used everywhere a stay
/// stores or shows its bed, so the format stays identical across the app.
String bedLabelFor(String roomNumber, Object bedNumber) =>
    'Room $roomNumber · Bed $bedNumber';

class PgBed extends Equatable {
  const PgBed({
    required this.id,
    required this.pgPropertyId,
    required this.roomId,
    required this.bedNumber,
    this.monthlyRent = 0,
    this.occupancyStatus = PgBedOccupancy.vacant,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String pgPropertyId;
  final String roomId;

  /// Position of the bed inside its room, starting at 1.
  final String bedNumber;

  /// Monthly rent for this bed in INR.
  final double monthlyRent;
  final PgBedOccupancy occupancyStatus;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  PgBed copyWith({
    String? id,
    String? pgPropertyId,
    String? roomId,
    String? bedNumber,
    double? monthlyRent,
    PgBedOccupancy? occupancyStatus,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return PgBed(
      id: id ?? this.id,
      pgPropertyId: pgPropertyId ?? this.pgPropertyId,
      roomId: roomId ?? this.roomId,
      bedNumber: bedNumber ?? this.bedNumber,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      occupancyStatus: occupancyStatus ?? this.occupancyStatus,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  PgBed deactivate() => copyWith(isActive: false);
  PgBed activate() => copyWith(isActive: true);

  @override
  List<Object?> get props => [
    id,
    pgPropertyId,
    roomId,
    bedNumber,
    monthlyRent,
    occupancyStatus,
    isActive,
    createdAt,
    updatedAt,
  ];
}

/// Occupancy of a bed. New beds start as [vacant].
enum PgBedOccupancy { vacant, occupied, reserved }

import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore document for a bed: libraries/{libraryId}/beds/{bedId}.
class PgBedDto {
  const PgBedDto({
    required this.id,
    required this.pgPropertyId,
    required this.roomId,
    required this.bedNumber,
    required this.monthlyRent,
    required this.occupancyStatus,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  static const String collectionName = 'beds';

  final String id;
  final String pgPropertyId;
  final String roomId;
  final String bedNumber;
  final double monthlyRent;

  /// Name of a [PgBedOccupancy] value, e.g. "vacant".
  final String occupancyStatus;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  factory PgBedDto.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return PgBedDto(
      id: doc.id,
      pgPropertyId: data['pgPropertyId'] as String? ?? '',
      roomId: data['roomId'] as String? ?? '',
      bedNumber: data['bedNumber'] as String? ?? '',
      monthlyRent: (data['monthlyRent'] as num?)?.toDouble() ?? 0,
      occupancyStatus: data['occupancyStatus'] as String? ?? 'vacant',
      isActive: data['isActive'] as bool? ?? true,
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pgPropertyId': pgPropertyId,
      'roomId': roomId,
      'bedNumber': bedNumber,
      'monthlyRent': monthlyRent,
      'occupancyStatus': occupancyStatus,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

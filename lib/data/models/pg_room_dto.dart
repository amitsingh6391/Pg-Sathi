import 'package:cloud_firestore/cloud_firestore.dart';

/// Firestore document for a room: libraries/{libraryId}/rooms/{roomId}.
class PgRoomDto {
  const PgRoomDto({
    required this.id,
    required this.pgPropertyId,
    required this.roomNumber,
    required this.bedCount,
    required this.roomType,
    this.floor,
    this.customSharingName,
    this.monthlyRentPerBed,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  static const String collectionName = 'rooms';

  final String id;
  final String pgPropertyId;
  final String roomNumber;
  final int bedCount;

  /// Name of a [PgRoomType] value, e.g. "double" or "custom".
  final String roomType;
  final String? floor;
  final String? customSharingName;
  final double? monthlyRentPerBed;
  final bool isActive;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  factory PgRoomDto.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return PgRoomDto(
      id: doc.id,
      pgPropertyId: data['pgPropertyId'] as String? ?? '',
      roomNumber: data['roomNumber'] as String? ?? '',
      bedCount: (data['bedCount'] as num?)?.toInt() ?? 0,
      roomType: data['roomType'] as String? ?? 'shared',
      floor: data['floor'] as String?,
      customSharingName: data['customSharingName'] as String?,
      monthlyRentPerBed: (data['monthlyRentPerBed'] as num?)?.toDouble(),
      isActive: data['isActive'] as bool? ?? true,
      createdAt: data['createdAt'] as Timestamp?,
      updatedAt: data['updatedAt'] as Timestamp?,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'pgPropertyId': pgPropertyId,
      'roomNumber': roomNumber,
      'bedCount': bedCount,
      'roomType': roomType,
      'floor': floor,
      'customSharingName': customSharingName,
      'monthlyRentPerBed': monthlyRentPerBed,
      'isActive': isActive,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }
}

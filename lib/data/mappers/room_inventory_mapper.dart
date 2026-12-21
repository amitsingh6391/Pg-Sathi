import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/entities/pg_bed.dart';
import '../../domain/entities/pg_room.dart';
import '../models/pg_bed_dto.dart';
import '../models/pg_room_dto.dart';

/// Mapper between PgRoom / PgBed entities and their Firestore DTOs.
class RoomInventoryMapper {
  const RoomInventoryMapper._();

  static PgRoom roomToEntity(PgRoomDto dto) {
    return PgRoom(
      id: dto.id,
      pgPropertyId: dto.pgPropertyId,
      roomNumber: dto.roomNumber,
      bedCount: dto.bedCount,
      floor: dto.floor,
      roomType:
          PgRoomType.values.asNameMap()[dto.roomType] ?? PgRoomType.shared,
      customSharingName: dto.customSharingName,
      monthlyRentPerBed: dto.monthlyRentPerBed,
      isActive: dto.isActive,
      createdAt: dto.createdAt?.toDate(),
      updatedAt: dto.updatedAt?.toDate(),
    );
  }

  static PgRoomDto roomToDto(PgRoom entity) {
    return PgRoomDto(
      id: entity.id,
      pgPropertyId: entity.pgPropertyId,
      roomNumber: entity.roomNumber,
      bedCount: entity.bedCount,
      roomType: entity.roomType.name,
      floor: entity.floor,
      customSharingName: entity.customSharingName,
      monthlyRentPerBed: entity.monthlyRentPerBed,
      isActive: entity.isActive,
      createdAt: _timestamp(entity.createdAt),
      updatedAt: _timestamp(entity.updatedAt),
    );
  }

  static PgBed bedToEntity(PgBedDto dto) {
    return PgBed(
      id: dto.id,
      pgPropertyId: dto.pgPropertyId,
      roomId: dto.roomId,
      bedNumber: dto.bedNumber,
      monthlyRent: dto.monthlyRent,
      occupancyStatus:
          PgBedOccupancy.values.asNameMap()[dto.occupancyStatus] ??
          PgBedOccupancy.vacant,
      isActive: dto.isActive,
      createdAt: dto.createdAt?.toDate(),
      updatedAt: dto.updatedAt?.toDate(),
    );
  }

  static PgBedDto bedToDto(PgBed entity) {
    return PgBedDto(
      id: entity.id,
      pgPropertyId: entity.pgPropertyId,
      roomId: entity.roomId,
      bedNumber: entity.bedNumber,
      monthlyRent: entity.monthlyRent,
      occupancyStatus: entity.occupancyStatus.name,
      isActive: entity.isActive,
      createdAt: _timestamp(entity.createdAt),
      updatedAt: _timestamp(entity.updatedAt),
    );
  }

  static Timestamp? _timestamp(DateTime? value) =>
      value == null ? null : Timestamp.fromDate(value);
}

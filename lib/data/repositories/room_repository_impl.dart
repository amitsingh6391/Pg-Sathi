import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../domain/core/failure.dart';
import '../../domain/entities/pg_bed.dart';
import '../../domain/entities/pg_room.dart';
import '../../domain/entities/pg_room_inventory.dart';
import '../../domain/failures/room_setup_failures.dart';
import '../../domain/repositories/room_repository.dart';
import '../mappers/room_inventory_mapper.dart';
import '../models/pg_bed_dto.dart';
import '../models/pg_room_dto.dart';
import '../utils/firebase_error_handler.dart';

class RoomRepositoryImpl implements RoomRepository {
  RoomRepositoryImpl({
    required this.firestore,
    this.retryDelay = const Duration(milliseconds: 400),
  });

  final FirebaseFirestore firestore;

  /// Wait between retries of a failed batch (scaled by attempt number).
  final Duration retryDelay;

  static const int _maxAttempts = 3;
  static const int _maxDeletesPerBatch = 400;

  CollectionReference<Map<String, dynamic>> _rooms(String libraryId) =>
      firestore
          .collection('libraries')
          .doc(libraryId)
          .collection(PgRoomDto.collectionName);

  CollectionReference<Map<String, dynamic>> _beds(String libraryId) => firestore
      .collection('libraries')
      .doc(libraryId)
      .collection(PgBedDto.collectionName);

  @override
  String generateId() =>
      firestore.collection(PgRoomDto.collectionName).doc().id;

  @override
  Future<Either<Failure, List<PgRoom>>> getRoomsByLibrary(
    String libraryId,
  ) async {
    return FirebaseErrorHandler.guard(() async {
      final query = await _rooms(libraryId).get();
      return query.docs
          .map(
            (doc) =>
                RoomInventoryMapper.roomToEntity(PgRoomDto.fromFirestore(doc)),
          )
          .toList();
    });
  }

  @override
  Future<Either<Failure, List<PgBed>>> getBedsByLibrary(
    String libraryId,
  ) async {
    return FirebaseErrorHandler.guard(() async {
      final query = await _beds(libraryId).get();
      return query.docs
          .map(
            (doc) =>
                RoomInventoryMapper.bedToEntity(PgBedDto.fromFirestore(doc)),
          )
          .toList();
    });
  }

  @override
  Future<Either<Failure, void>> saveRoomChanges({
    required String libraryId,
    List<PgRoom> rooms = const [],
    List<PgBed> beds = const [],
    List<String> deletedRoomIds = const [],
    List<String> deletedBedIds = const [],
  }) async {
    final writeCount =
        rooms.length + beds.length + deletedRoomIds.length + deletedBedIds.length;
    if (writeCount == 0) return const Right(null);
    if (writeCount > _maxDeletesPerBatch) {
      return const Left(
        RoomSetupSaveFailure(
          partial: false,
          message: 'Too many changes at once. Make the change in smaller steps.',
        ),
      );
    }

    return FirebaseErrorHandler.guard(() async {
      final writes = firestore.batch();
      for (final room in rooms) {
        writes.set(
          _rooms(libraryId).doc(room.id),
          RoomInventoryMapper.roomToDto(room).toFirestore(),
        );
      }
      for (final bed in beds) {
        writes.set(
          _beds(libraryId).doc(bed.id),
          RoomInventoryMapper.bedToDto(bed).toFirestore(),
        );
      }
      for (final id in deletedBedIds) {
        writes.delete(_beds(libraryId).doc(id));
      }
      for (final id in deletedRoomIds) {
        writes.delete(_rooms(libraryId).doc(id));
      }
      await writes.commit();
    });
  }

  @override
  Future<Either<Failure, void>> commitRoomInventory({
    required String libraryId,
    required List<List<PgRoomInventory>> batches,
  }) async {
    try {
      for (final batch in batches) {
        await _commitWithRetry(() => _writeBatch(libraryId, batch));
      }
      return const Right(null);
    } catch (_) {
      // Remove everything this call may have written, including any batch
      // whose commit outcome was unknown. Deleting a missing doc is a no-op.
      final removed = await _removeAll(libraryId, batches);
      return Left(
        removed
            ? const RoomSetupSaveFailure(
                partial: false,
                message:
                    'Rooms could not be saved, so nothing was added. Please try again.',
              )
            : const RoomSetupSaveFailure(
                partial: true,
                message:
                    'Saving stopped partway and some rooms could not be removed. '
                    'Check the rooms list before trying again.',
              ),
      );
    }
  }

  Future<void> _writeBatch(String libraryId, List<PgRoomInventory> batch) {
    final writes = firestore.batch();
    for (final item in batch) {
      writes.set(
        _rooms(libraryId).doc(item.room.id),
        RoomInventoryMapper.roomToDto(item.room).toFirestore(),
      );
      for (final bed in item.beds) {
        writes.set(
          _beds(libraryId).doc(bed.id),
          RoomInventoryMapper.bedToDto(bed).toFirestore(),
        );
      }
    }
    return writes.commit();
  }

  Future<void> _commitWithRetry(Future<void> Function() commit) async {
    for (var attempt = 1; ; attempt++) {
      try {
        await commit();
        return;
      } catch (_) {
        if (attempt >= _maxAttempts) rethrow;
        await Future<void>.delayed(retryDelay * attempt);
      }
    }
  }

  /// Deletes every room and bed in [batches]. Returns false if any delete
  /// still fails after retries.
  Future<bool> _removeAll(
    String libraryId,
    List<List<PgRoomInventory>> batches,
  ) async {
    final roomIds = <String>[];
    final bedIds = <String>[];
    for (final batch in batches) {
      for (final item in batch) {
        roomIds.add(item.room.id);
        bedIds.addAll(item.beds.map((b) => b.id));
      }
    }

    final refs = [
      for (final id in bedIds) _beds(libraryId).doc(id),
      for (final id in roomIds) _rooms(libraryId).doc(id),
    ];

    try {
      for (var start = 0; start < refs.length; start += _maxDeletesPerBatch) {
        final end = (start + _maxDeletesPerBatch).clamp(0, refs.length);
        final chunk = refs.sublist(start, end);
        await _commitWithRetry(() {
          final deletes = firestore.batch();
          for (final ref in chunk) {
            deletes.delete(ref);
          }
          return deletes.commit();
        });
      }
      return true;
    } catch (_) {
      return false;
    }
  }
}

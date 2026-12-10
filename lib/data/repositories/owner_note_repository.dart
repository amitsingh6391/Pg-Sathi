import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';

import '../../domain/core/failure.dart';
import '../../domain/entities/owner_note.dart';

class _OwnerNoteFailure extends Failure {
  const _OwnerNoteFailure({super.message});
}

const _kCollection = 'admin_owner_notes';

/// Repository for admin owner follow-up notes.
class OwnerNoteRepository {
  const OwnerNoteRepository({required this.firestore});

  final FirebaseFirestore firestore;

  /// Gets all notes for an owner, sorted by newest first.
  Future<Either<Failure, List<OwnerNote>>> getNotes(String ownerId) async {
    try {
      final snap = await firestore
          .collection(_kCollection)
          .where('ownerId', isEqualTo: ownerId)
          .get();
      final notes = snap.docs.map((d) => _fromFirestore(d)).toList();
      notes.sort((a, b) {
        final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
      return Right(notes);
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to get notes: $e'));
    }
  }

  /// Gets notes whose follow-up date falls within [start, end).
  Future<Either<Failure, List<OwnerNote>>> getFollowUpsBetween(
    DateTime start,
    DateTime end,
  ) async {
    try {
      final snap = await firestore
          .collection(_kCollection)
          .where(
            'followUpDate',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          )
          .where('followUpDate', isLessThan: Timestamp.fromDate(end))
          .get();
      final notes = snap.docs.map(_fromFirestore).toList();
      notes.sort((a, b) => a.followUpDate!.compareTo(b.followUpDate!));
      return Right(notes);
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to get follow-ups: $e'));
    }
  }

  /// Adds a new note for an owner.
  Future<Either<Failure, OwnerNote>> addNote(OwnerNote note) async {
    try {
      final docRef = firestore.collection(_kCollection).doc();
      final data = {
        'ownerId': note.ownerId,
        'adminId': note.adminId,
        'note': note.note,
        'followUpDate': _toTimestamp(note.followUpDate),
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      await docRef.set(data);
      return Right(
        OwnerNote(
          id: docRef.id,
          ownerId: note.ownerId,
          adminId: note.adminId,
          note: note.note,
          followUpDate: note.followUpDate,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        ),
      );
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to add note: $e'));
    }
  }

  /// Updates an existing note's text and follow-up date.
  Future<Either<Failure, OwnerNote>> updateNote(OwnerNote note) async {
    try {
      await firestore.collection(_kCollection).doc(note.id).update({
        'note': note.note,
        'followUpDate': _toTimestamp(note.followUpDate),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Right(note.copyWith(updatedAt: DateTime.now()));
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to update note: $e'));
    }
  }

  /// Sets or clears (null) only the follow-up date of a note.
  Future<Either<Failure, void>> setFollowUpDate(
    String noteId,
    DateTime? date,
  ) async {
    try {
      await firestore.collection(_kCollection).doc(noteId).update({
        'followUpDate': _toTimestamp(date),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return const Right(null);
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to set follow-up: $e'));
    }
  }

  /// Deletes a note.
  Future<Either<Failure, void>> deleteNote(String noteId) async {
    try {
      await firestore.collection(_kCollection).doc(noteId).delete();
      return const Right(null);
    } catch (e) {
      return Left(_OwnerNoteFailure(message: 'Failed to delete note: $e'));
    }
  }

  Timestamp? _toTimestamp(DateTime? date) =>
      date == null ? null : Timestamp.fromDate(date);

  OwnerNote _fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OwnerNote(
      id: doc.id,
      ownerId: data['ownerId'] as String? ?? '',
      adminId: data['adminId'] as String? ?? '',
      note: data['note'] as String? ?? '',
      followUpDate: (data['followUpDate'] as Timestamp?)?.toDate(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }
}

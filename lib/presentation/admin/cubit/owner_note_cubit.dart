import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/owner_note_repository.dart';
import '../../../domain/entities/owner_note.dart';

enum OwnerNoteStatus { initial, loading, loaded, error }

class OwnerNoteState extends Equatable {
  const OwnerNoteState({
    this.status = OwnerNoteStatus.initial,
    this.notes = const [],
    this.errorMessage,
  });

  final OwnerNoteStatus status;
  final List<OwnerNote> notes;
  final String? errorMessage;

  bool get isLoading => status == OwnerNoteStatus.loading;
  OwnerNoteState copyWith({
    OwnerNoteStatus? status,
    List<OwnerNote>? notes,
    String? errorMessage,
  }) {
    return OwnerNoteState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, notes, errorMessage];
}

/// Cubit for managing admin owner follow-up notes.
class OwnerNoteCubit extends Cubit<OwnerNoteState> {
  OwnerNoteCubit({required this.repository}) : super(const OwnerNoteState());

  final OwnerNoteRepository repository;

  /// Loads all notes for an owner.
  Future<void> loadNotes(String ownerId) async {
    emit(state.copyWith(status: OwnerNoteStatus.loading));
    final result = await repository.getNotes(ownerId);
    if (isClosed) return;
    result.fold(
      (f) => emit(
        state.copyWith(status: OwnerNoteStatus.error, errorMessage: f.message),
      ),
      (notes) =>
          emit(state.copyWith(status: OwnerNoteStatus.loaded, notes: notes)),
    );
  }

  /// Adds a new note.
  Future<void> addNote({
    required String ownerId,
    required String adminId,
    required String noteText,
    DateTime? followUpDate,
  }) async {
    final note = OwnerNote(
      id: '',
      ownerId: ownerId,
      adminId: adminId,
      note: noteText,
      followUpDate: followUpDate,
    );
    final result = await repository.addNote(note);
    result.fold(
      (f) => emit(
        state.copyWith(status: OwnerNoteStatus.error, errorMessage: f.message),
      ),
      (newNote) => emit(
        state.copyWith(
          status: OwnerNoteStatus.loaded,
          notes: [newNote, ...state.notes],
        ),
      ),
    );
  }

  /// Updates an existing note with the given text and follow-up date.
  Future<void> updateNote(OwnerNote updated) async {
    final result = await repository.updateNote(updated);
    result.fold(
      (f) => emit(
        state.copyWith(status: OwnerNoteStatus.error, errorMessage: f.message),
      ),
      (updatedNote) {
        final index = state.notes.indexWhere((n) => n.id == updatedNote.id);
        if (index >= 0) {
          final updatedList = List<OwnerNote>.from(state.notes);
          updatedList[index] = updatedNote;
          emit(
            state.copyWith(status: OwnerNoteStatus.loaded, notes: updatedList),
          );
        }
      },
    );
  }

  /// Deletes a note.
  Future<void> deleteNote(String noteId) async {
    final result = await repository.deleteNote(noteId);
    result.fold(
      (f) => emit(
        state.copyWith(status: OwnerNoteStatus.error, errorMessage: f.message),
      ),
      (_) => emit(
        state.copyWith(
          status: OwnerNoteStatus.loaded,
          notes: state.notes.where((n) => n.id != noteId).toList(),
        ),
      ),
    );
  }
}

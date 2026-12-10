import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/owner_note_repository.dart';
import '../../../domain/entities/owner_note.dart';
import '../utils/follow_up_date_utils.dart';

enum FollowUpCallsStatus { initial, loading, loaded, error }

class FollowUpCallsState extends Equatable {
  const FollowUpCallsState({
    required this.month,
    required this.selectedDay,
    this.status = FollowUpCallsStatus.initial,
    this.notes = const [],
    this.ownerNotes = const {},
    this.errorMessage,
  });

  /// First day of the month shown in the calendar.
  final DateTime month;
  final DateTime selectedDay;
  final FollowUpCallsStatus status;

  /// Every follow-up in [month], sorted by call date.
  final List<OwnerNote> notes;

  /// All notes per owner, loaded for owners with a call on the selected day.
  final Map<String, List<OwnerNote>> ownerNotes;
  final String? errorMessage;

  bool get isLoading => status == FollowUpCallsStatus.loading;

  /// Follow-ups scheduled for [selectedDay].
  List<OwnerNote> get notesForSelectedDay => notesOn(selectedDay);

  List<OwnerNote> notesOn(DateTime day) {
    final target = FollowUpDateUtils.dayStart(day);
    return notes
        .where((n) => FollowUpDateUtils.dayStart(n.followUpDate!) == target)
        .toList();
  }

  FollowUpCallsState copyWith({
    DateTime? month,
    DateTime? selectedDay,
    FollowUpCallsStatus? status,
    List<OwnerNote>? notes,
    Map<String, List<OwnerNote>>? ownerNotes,
    String? errorMessage,
  }) {
    return FollowUpCallsState(
      month: month ?? this.month,
      selectedDay: selectedDay ?? this.selectedDay,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      ownerNotes: ownerNotes ?? this.ownerNotes,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    month,
    selectedDay,
    status,
    notes,
    ownerNotes,
    errorMessage,
  ];
}

/// Cubit for the admin follow-up call calendar.
class FollowUpCallsCubit extends Cubit<FollowUpCallsState> {
  FollowUpCallsCubit({required this.repository}) : super(_initialState());

  final OwnerNoteRepository repository;

  static FollowUpCallsState _initialState() {
    final today = FollowUpDateUtils.dayStart(DateTime.now());
    return FollowUpCallsState(
      month: DateTime(today.year, today.month),
      selectedDay: today,
    );
  }

  /// Loads all follow-ups for the month containing [month].
  /// Selects today when it falls in that month, otherwise the 1st.
  Future<void> loadMonth(DateTime month) async {
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1);
    final today = FollowUpDateUtils.dayStart(DateTime.now());
    final selectedDay = today.isAfter(start) && today.isBefore(end)
        ? today
        : start;

    emit(
      state.copyWith(
        month: start,
        selectedDay: selectedDay,
        status: FollowUpCallsStatus.loading,
      ),
    );
    final result = await repository.getFollowUpsBetween(start, end);
    if (isClosed) return;
    result.fold(
      (f) => emit(
        state.copyWith(
          status: FollowUpCallsStatus.error,
          errorMessage: f.message,
        ),
      ),
      (notes) => emit(
        state.copyWith(status: FollowUpCallsStatus.loaded, notes: notes),
      ),
    );
    await loadOwnerNotes();
  }

  void selectDay(DateTime day) {
    emit(state.copyWith(selectedDay: FollowUpDateUtils.dayStart(day)));
    loadOwnerNotes();
  }

  /// Fetches every note of the owners with a call on the selected day,
  /// skipping owners already loaded.
  Future<void> loadOwnerNotes() async {
    final ownerIds = state.notesForSelectedDay
        .map((n) => n.ownerId)
        .where((id) => !state.ownerNotes.containsKey(id))
        .toSet();
    for (final ownerId in ownerIds) {
      final result = await repository.getNotes(ownerId);
      if (isClosed) return;
      result.fold(
        (_) {},
        (notes) => emit(
          state.copyWith(ownerNotes: {...state.ownerNotes, ownerId: notes}),
        ),
      );
    }
  }

  /// Clears the follow-up date once the owner has been called.
  Future<void> markDone(OwnerNote note) async {
    final result = await repository.setFollowUpDate(note.id, null);
    result.fold(
      (f) => emit(
        state.copyWith(
          status: FollowUpCallsStatus.error,
          errorMessage: f.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: FollowUpCallsStatus.loaded,
          notes: state.notes.where((n) => n.id != note.id).toList(),
        ),
      ),
    );
  }

  /// Moves a follow-up to another day.
  Future<void> reschedule(OwnerNote note, DateTime date) async {
    final result = await repository.setFollowUpDate(note.id, date);
    result.fold(
      (f) => emit(
        state.copyWith(
          status: FollowUpCallsStatus.error,
          errorMessage: f.message,
        ),
      ),
      (_) => emit(
        state.copyWith(
          status: FollowUpCallsStatus.loaded,
          notes: state.notes
              .map((n) => n.id == note.id ? n.copyWith(followUpDate: date) : n)
              .toList(),
        ),
      ),
    );
  }
}

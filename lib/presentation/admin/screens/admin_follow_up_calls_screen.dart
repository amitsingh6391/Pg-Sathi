import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../domain/entities/library_summary.dart';
import '../../../domain/entities/owner_note.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/admin_analytics_cubit.dart';
import '../cubit/follow_up_calls_cubit.dart';
import '../widgets/follow_up_calls/follow_up_call_tile.dart';
import '../widgets/follow_up_calls/follow_up_month_grid.dart';
import '../widgets/library_management/library_actions.dart';

/// Calendar of owner call-backs. Pick a day to see who to call that day.
/// Needs [FollowUpCallsCubit] and [AdminAnalyticsCubit] above it in the tree.
class AdminFollowUpCallsScreen extends StatelessWidget {
  const AdminFollowUpCallsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final libraries = context
        .watch<AdminAnalyticsCubit>()
        .state
        .librarySummaries;
    final libraryByOwner = <String, LibrarySummary>{};
    for (final library in libraries) {
      libraryByOwner.putIfAbsent(library.ownerId, () => library);
    }

    return Scaffold(
      backgroundColor: AppUIConstants.background,
      appBar: AppBar(
        title: const Text('Follow-up Calls'),
        backgroundColor: AppUIConstants.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: BlocBuilder<FollowUpCallsCubit, FollowUpCallsState>(
        builder: (context, state) {
          final cubit = context.read<FollowUpCallsCubit>();
          return Column(
            children: [
              Container(
                color: AppUIConstants.surface,
                child: FollowUpMonthGrid(
                  month: state.month,
                  selectedDay: state.selectedDay,
                  countOn: (day) => state.notesOn(day).length,
                  onDaySelected: cubit.selectDay,
                  onMonthChanged: cubit.loadMonth,
                ),
              ),
              Expanded(child: _buildDayList(context, state, libraryByOwner)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDayList(
    BuildContext context,
    FollowUpCallsState state,
    Map<String, LibrarySummary> libraryByOwner,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == FollowUpCallsStatus.error) {
      return Center(
        child: Text(
          state.errorMessage ?? 'Could not load follow-ups',
          style: AppUIConstants.bodySm.copyWith(color: AppUIConstants.error),
        ),
      );
    }

    final notes = state.notesForSelectedDay;
    final cubit = context.read<FollowUpCallsCubit>();
    final dayLabel = DateFormat('EEEE, d MMM').format(state.selectedDay);

    return ListView(
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      children: [
        Padding(
          padding: const EdgeInsets.only(
            bottom: AppUIConstants.spacingSm,
            left: 4,
          ),
          child: Text(
            notes.isEmpty
                ? 'No calls on $dayLabel'
                : '${notes.length} call${notes.length == 1 ? '' : 's'} on $dayLabel',
            style: AppUIConstants.bodySm.copyWith(
              fontWeight: FontWeight.w600,
              color: AppUIConstants.textSecondary,
            ),
          ),
        ),
        for (final note in notes)
          _buildTile(
            context,
            cubit,
            note,
            libraryByOwner[note.ownerId],
            state.ownerNotes[note.ownerId] ?? const [],
          ),
      ],
    );
  }

  Widget _buildTile(
    BuildContext context,
    FollowUpCallsCubit cubit,
    OwnerNote note,
    LibrarySummary? library,
    List<OwnerNote> ownerNotes,
  ) {
    return FollowUpCallTile(
      note: note,
      otherNotes: ownerNotes.where((n) => n.id != note.id).toList(),
      ownerName: library?.ownerName ?? 'Unknown owner',
      libraryName: library?.libraryName,
      onCall: library == null ? null : () => callLibraryOwner(context, library),
      onWhatsApp: library == null
          ? null
          : () => whatsAppLibraryOwner(context, library),
      onReschedule: (date) => cubit.reschedule(note, date),
      onDone: () => cubit.markDone(note),
    );
  }
}

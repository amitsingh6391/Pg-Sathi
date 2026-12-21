import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app_ui_constants.dart';

import '../../../../domain/entities/library.dart';
import '../../../../domain/usecases/get_occupied_beds.dart';
import '../../cubit/occupied_seats_cubit.dart';
import 'occupied_seats_empty_views.dart';
import 'occupied_seats_student_card.dart';

/// Scrollable list of resident stays. An optional [header] (summary, filters,
/// bed map) scrolls together with the cards so the whole screen is one
/// pull-to-refresh surface.
class OccupiedBedsList extends StatelessWidget {
  const OccupiedBedsList({
    super.key,
    required this.residents,
    required this.isActionInProgress,
    required this.onCancel,
    required this.onEdit,
    required this.onSendReminder,
    required this.onConvertPending,
    required this.libraryId,
    required this.library,
    this.emptyMessage,
    this.emptyIcon,
    this.hasActiveSearch = false,
    this.searchQuery = '',
    this.onReassign,
    this.onRefund,
    this.showExpired = false,
    this.showCancelled = false,
    this.header,
    this.onClearSearch,
    this.emptyActionLabel,
    this.onEmptyAction,
  });

  final List<OccupiedBedInfo> residents;
  final bool isActionInProgress;
  final void Function(OccupiedBedInfo) onCancel;
  final void Function(OccupiedBedInfo) onEdit;
  final void Function(OccupiedBedInfo) onSendReminder;
  final void Function(OccupiedBedInfo resident, {bool forUpcomingPlan})
  onConvertPending;
  final void Function(OccupiedBedInfo)? onReassign;
  final void Function(OccupiedBedInfo)? onRefund;
  final String libraryId;
  final Library library;
  final String? emptyMessage;
  final IconData? emptyIcon;
  final bool hasActiveSearch;
  final String searchQuery;
  final bool showExpired;
  final bool showCancelled;
  final Widget? header;
  final VoidCallback? onClearSearch;
  final String? emptyActionLabel;
  final VoidCallback? onEmptyAction;

  @override
  Widget build(BuildContext context) {
    final headerOffset = header != null ? 1 : 0;
    final isEmpty = residents.isEmpty;
    // [header] + (empty view | result count + cards)
    final bodyCount = isEmpty
        ? 1
        : residents.length + (hasActiveSearch ? 1 : 0);

    return RefreshIndicator(
      onRefresh: () => context.read<OccupiedSeatsCubit>().refresh(),
      color: AppUIConstants.primaryLight,
      backgroundColor: AppUIConstants.surfaceMuted,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        itemCount: headerOffset + bodyCount,
        itemBuilder: (context, index) {
          if (header != null && index == 0) return header!;
          final i = index - headerOffset;

          if (isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 12),
              child: hasActiveSearch
                  ? OccupiedBedsSearchEmptyView(
                      searchQuery: searchQuery,
                      onClear: onClearSearch,
                    )
                  : OccupiedBedsEmptyView(
                      message: emptyMessage ?? 'No residents',
                      icon: emptyIcon,
                      actionLabel: emptyActionLabel,
                      onAction: onEmptyAction,
                    ),
            );
          }

          if (hasActiveSearch && i == 0) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                '${residents.length} ${residents.length == 1 ? 'resident' : 'residents'} found',
                style: AppUIConstants.caption,
              ),
            );
          }

          final resident = residents[i - (hasActiveSearch ? 1 : 0)];

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: OccupiedBedsStudentCard(
              key: ValueKey('${resident.bedId}-${resident.membership.id}'),
              bedInfo: resident,
              isActionInProgress: isActionInProgress,
              onCancel: () => onCancel(resident),
              onEdit: () => onEdit(resident),
              onSendReminder: () => onSendReminder(resident),
              onConvertPending: onConvertPending,
              onReassign: onReassign != null
                  ? () => onReassign!(resident)
                  : null,
              onRefund: () => onRefund?.call(resident),
              libraryId: libraryId,
              library: library,
              highlightQuery: hasActiveSearch ? searchQuery : null,
              showExpired: showExpired,
              showCancelled: showCancelled,
            ),
          );
        },
      ),
    );
  }
}

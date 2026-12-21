import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/library.dart';
import '../../../domain/room_setup/room_group.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/room_setup_cubit.dart';
import '../cubit/room_setup_state.dart';
import '../widgets/room_setup/room_setup_widgets.dart';
import 'room_setup_complete_screen.dart';

/// Every room that will be created, with its beds. Nothing is saved until
/// the owner taps "Confirm & Create Rooms".
class RoomSetupReviewScreen extends StatelessWidget {
  const RoomSetupReviewScreen({super.key, required this.library});

  final Library library;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<RoomSetupCubit, RoomSetupState>(
      listenWhen: (previous, current) =>
          previous.status != current.status &&
          (current.status == RoomSetupStatus.saved ||
              current.status == RoomSetupStatus.error),
      listener: (context, state) {
        if (state.status == RoomSetupStatus.saved && state.result != null) {
          HapticFeedback.heavyImpact();
          final result = state.result!;
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) => RoomSetupCompleteScreen(
                library: library,
                roomCount: result.roomCount,
                bedCount: result.bedCount,
              ),
            ),
            (route) => route.isFirst,
          );
        } else if (state.status == RoomSetupStatus.error) {
          HapticFeedback.heavyImpact();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                state.failure?.message ?? 'Could not create rooms. Try again.',
              ),
              backgroundColor: AppUIConstants.error,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        final isSaving = state.isSaving;
        final rooms = [
          for (final group in state.groups)
            for (final number in group.roomNumbers)
              (number: number, group: group),
        ];

        return PopScope(
          // Block back navigation while rooms are being written.
          canPop: !isSaving,
          child: Scaffold(
            backgroundColor: AppUIConstants.background,
            appBar: AppBar(
              title: const Text('Review Rooms'),
              automaticallyImplyLeading: !isSaving,
            ),
            body: Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    itemCount: rooms.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: RoomSetupSummaryCard(summary: state.summary),
                        );
                      }
                      final room = rooms[index - 1];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RoomPreviewCard(
                          roomNumber: room.number,
                          group: room.group,
                        ),
                      );
                    },
                  ),
                ),
                _BottomActions(
                  isSaving: isSaving,
                  onBack: () => Navigator.of(context).pop(),
                  onConfirm: () => context.read<RoomSetupCubit>().submit(),
                  roomCount: state.summary.roomCount,
                  bedCount: state.summary.bedCount,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _RoomPreviewCard extends StatelessWidget {
  const _RoomPreviewCard({required this.roomNumber, required this.group});

  final String roomNumber;
  final RoomGroup group;

  @override
  Widget build(BuildContext context) {
    final beds = group.sharing.bedsPerRoom;
    return Container(
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        border: Border.all(color: AppUIConstants.border),
      ),
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        title: Text('Room $roomNumber', style: AppUIConstants.bodyLg),
        subtitle: Text(
          '${group.sharing.label} · $beds ${beds == 1 ? 'bed' : 'beds'}',
          style: AppUIConstants.caption,
        ),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 1; i <= beds; i++)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Expanded(child: Text('Bed $i', style: AppUIConstants.bodyMd)),
                  Text(
                    '${formatRupees(group.rentPerBed)}/month',
                    style: AppUIConstants.bodySm,
                  ),
                  const SizedBox(width: 10),
                  const _VacantBadge(),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _VacantBadge extends StatelessWidget {
  const _VacantBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppUIConstants.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      ),
      child: const Text(
        'Vacant',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppUIConstants.success,
        ),
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions({
    required this.isSaving,
    required this.onBack,
    required this.onConfirm,
    required this.roomCount,
    required this.bedCount,
  });

  final bool isSaving;
  final VoidCallback onBack;
  final VoidCallback onConfirm;
  final int roomCount;
  final int bedCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppUIConstants.surface,
        border: Border(top: BorderSide(color: AppUIConstants.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: isSaving ? null : onBack,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppUIConstants.radiusMd,
                    ),
                  ),
                  side: const BorderSide(color: AppUIConstants.border),
                ),
                child: const Text('Back to Edit'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: isSaving || roomCount == 0 ? null : onConfirm,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50),
                  backgroundColor: AppUIConstants.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppUIConstants.radiusMd,
                    ),
                  ),
                ),
                child: isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Confirm & Create Rooms',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/membership.dart';
import '../../../../domain/entities/pg_bed.dart';
import '../../../../domain/entities/pg_room.dart';
import '../../../core/app_ui_constants.dart';
import '../../cubit/membership_assignment_state.dart';
import 'bed_occupant_details_sheet.dart';
import 'membership_header_widgets.dart';

/// Step 2 of the assignment flow: pick a bed.
///
/// Bed-first: every active bed of the PG is shown at once, grouped by room,
/// with its status (free, taken and by whom, or reserved) and its own rent.
/// A room filter narrows the view when there are many rooms. Taken beds stay
/// selectable so an owner can book a future date.
class BedSelectionCard extends StatefulWidget {
  const BedSelectionCard({
    super.key,
    required this.state,
    required this.onSetUpRooms,
    required this.isCollapsed,
    required this.enabled,
    required this.onBedSelected,
    required this.onChangeSelection,
  });

  final MembershipAssignmentState state;

  /// Opens room setup when the PG has no rooms yet.
  final VoidCallback onSetUpRooms;
  final bool isCollapsed;
  final bool enabled;

  /// Called with the bed id and its room id when the owner taps a bed.
  final void Function(String bedId, String roomId) onBedSelected;
  final VoidCallback onChangeSelection;

  @override
  State<BedSelectionCard> createState() => _BedSelectionCardState();
}

class _BedSelectionCardState extends State<BedSelectionCard> {
  /// Room shown on its own. Null means all rooms.
  String? _filterRoomId;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final bedId = state.selectedBedId;
    if (widget.isCollapsed && bedId != null) {
      return _CollapsedSelectionSummary(
        label: state.selectedBedLabel ?? 'Bed selected',
        roomLabel: state.selectedRoomLabel,
        rent: state.selectedBed?.monthlyRent,
        onChangeSelection: widget.onChangeSelection,
      );
    }

    final rooms = state.activeRooms;
    final beds = state.activeBeds;

    final filterId = rooms.any((r) => r.id == _filterRoomId)
        ? _filterRoomId
        : null;
    final visibleRooms = filterId == null
        ? rooms
        : rooms.where((r) => r.id == filterId).toList();

    final total = beds.length;
    final free = beds
        .where((b) => state.existingMembershipForBed(b.id) == null)
        .length;

    return MembershipStepCard(
      icon: Icons.bed_rounded,
      title: 'Choose a bed',
      subtitle: 'Tap a free bed. Its room and rent are picked for you',
      child: rooms.isEmpty
          ? _NoRoomsHint(onSetUpRooms: widget.onSetUpRooms)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '$free free of $total beds',
                        style: AppUIConstants.labelMd,
                      ),
                    ),
                    const _Legend(),
                  ],
                ),
                const SizedBox(height: 12),
                if (rooms.length > 1) ...[
                  _RoomFilterChips(
                    rooms: rooms,
                    bedsOf: (room) => _bedsOf(state, room),
                    selectedId: filterId,
                    isHeld: (bed) =>
                        state.existingMembershipForBed(bed.id) != null,
                    onSelected: (id) => setState(() => _filterRoomId = id),
                  ),
                  const SizedBox(height: 14),
                ],
                for (final room in visibleRooms) ...[
                  _RoomBeds(
                    room: room,
                    beds: _bedsOf(state, room),
                    state: state,
                    enabled: widget.enabled,
                    onBedTap: (bed) => widget.onBedSelected(bed.id, bed.roomId),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  'Taken beds can still be booked for a future date.',
                  style: AppUIConstants.caption,
                ),
              ],
            ),
    );
  }
}

/// Beds of one room, ordered by bed number.
List<PgBed> _bedsOf(MembershipAssignmentState state, PgRoom room) {
  final beds = state.activeBeds.where((b) => b.roomId == room.id).toList()
    ..sort((a, b) => a.bedNumber.compareTo(b.bedNumber));
  return beds;
}

// ===========================================================================
// Room filter
// ===========================================================================

class _RoomFilterChips extends StatelessWidget {
  const _RoomFilterChips({
    required this.rooms,
    required this.bedsOf,
    required this.isHeld,
    required this.selectedId,
    required this.onSelected,
  });

  final List<PgRoom> rooms;
  final List<PgBed> Function(PgRoom room) bedsOf;
  final bool Function(PgBed bed) isHeld;
  final String? selectedId;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _FilterChip(
            label: 'All rooms',
            selected: selectedId == null,
            onTap: () => onSelected(null),
          ),
          for (final room in rooms) ...[
            const SizedBox(width: 8),
            _FilterChip(
              label:
                  'Room ${room.roomNumber} · '
                  '${bedsOf(room).where((b) => !isHeld(b)).length} free',
              selected: selectedId == room.id,
              onTap: () => onSelected(room.id),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppUIConstants.primary : AppUIConstants.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppUIConstants.primary : AppUIConstants.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : AppUIConstants.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

// ===========================================================================
// Beds of one room
// ===========================================================================

enum _BedStatus { free, selected, occupied, reserved }

class _RoomBeds extends StatelessWidget {
  const _RoomBeds({
    required this.room,
    required this.beds,
    required this.state,
    required this.enabled,
    required this.onBedTap,
  });

  final PgRoom room;
  final List<PgBed> beds;
  final MembershipAssignmentState state;
  final bool enabled;
  final ValueChanged<PgBed> onBedTap;

  @override
  Widget build(BuildContext context) {
    final free = beds
        .where((b) => state.existingMembershipForBed(b.id) == null)
        .length;
    final isFull = beds.isNotEmpty && free == 0;
    final rents = beds.map((b) => b.monthlyRent).toSet();
    final rentText = rents.isEmpty
        ? 'No rent set'
        : rents.length == 1
        ? '₹${rents.first.toStringAsFixed(0)}/month'
        : 'from ₹${rents.reduce((a, b) => a < b ? a : b).toStringAsFixed(0)}/month';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Room ${room.roomNumber} · ${room.sharingLabel}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppUIConstants.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$rentText · ${isFull ? 'Full' : '$free of ${beds.length} free'}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isFull
                    ? AppUIConstants.error
                    : AppUIConstants.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (beds.isEmpty)
          const _Hint(
            icon: Icons.info_outline_rounded,
            text: 'This room has no active beds.',
          )
        else
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppUIConstants.surface,
              borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
              border: Border.all(color: AppUIConstants.border),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final bed in beds)
                  _BedTile(
                    label: 'Bed ${bed.bedNumber}',
                    status: _statusOf(bed),
                    holderName: _holderName(bed),
                    enabled: enabled,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      onBedTap(bed);
                    },
                    onLongPress: _statusOf(bed) == _BedStatus.free
                        ? null
                        : () => showBedOccupantDetailsSheet(
                            context,
                            bedLabel: bedLabelFor(
                              room.roomNumber,
                              bed.bedNumber,
                            ),
                            occupants: sortedBedOccupants(
                              state.memberships.where((m) => m.bedId == bed.id),
                            ),
                          ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  _BedStatus _statusOf(PgBed bed) {
    if (state.selectedBedId == bed.id) return _BedStatus.selected;
    final holder = state.existingMembershipForBed(bed.id);
    if (holder == null) return _BedStatus.free;
    return holder.status == MembershipStatus.pendingPayment
        ? _BedStatus.reserved
        : _BedStatus.occupied;
  }

  String? _holderName(PgBed bed) {
    final holder = state.existingMembershipForBed(bed.id);
    if (holder == null) return null;
    final name = holder.studentName?.trim() ?? '';
    return name.isNotEmpty ? name : holder.phoneNumber;
  }
}

class _BedTile extends StatelessWidget {
  const _BedTile({
    required this.label,
    required this.status,
    required this.enabled,
    required this.onTap,
    this.holderName,
    this.onLongPress,
  });

  final String label;
  final _BedStatus status;
  final String? holderName;
  final bool enabled;
  final VoidCallback onTap;

  /// Shows the tenants on an occupied or reserved bed. Null for free beds.
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color border, Color fg, String sub) = switch (status) {
      _BedStatus.selected => (
        AppUIConstants.primary,
        AppUIConstants.primary,
        Colors.white,
        'Selected',
      ),
      _BedStatus.free => (
        AppUIConstants.surface,
        AppUIConstants.success.withValues(alpha: 0.6),
        AppUIConstants.textPrimary,
        'Free',
      ),
      _BedStatus.occupied => (
        AppUIConstants.surfaceMuted,
        AppUIConstants.border,
        AppUIConstants.textSecondary,
        holderName ?? 'Occupied',
      ),
      _BedStatus.reserved => (
        AppUIConstants.warning.withValues(alpha: 0.08),
        AppUIConstants.warning.withValues(alpha: 0.5),
        AppUIConstants.textPrimary,
        holderName ?? 'Reserved',
      ),
    };
    final subColor = status == _BedStatus.selected
        ? Colors.white.withValues(alpha: 0.9)
        : AppUIConstants.textSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 96,
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
            border: Border.all(
              color: border,
              width: status == _BedStatus.selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: subColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _dot(AppUIConstants.success),
        const SizedBox(width: 4),
        Text('Free', style: AppUIConstants.caption),
        const SizedBox(width: 8),
        _dot(AppUIConstants.textTertiary),
        const SizedBox(width: 4),
        Text('Taken', style: AppUIConstants.caption),
        const SizedBox(width: 8),
        _dot(AppUIConstants.warning),
        const SizedBox(width: 4),
        Text('Reserved', style: AppUIConstants.caption),
      ],
    );
  }

  Widget _dot(Color color) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _NoRoomsHint extends StatelessWidget {
  const _NoRoomsHint({required this.onSetUpRooms});

  final VoidCallback onSetUpRooms;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _Hint(
          icon: Icons.meeting_room_rounded,
          text:
              'No rooms yet. Set up rooms and beds, with rent for each bed, '
              'before assigning a resident.',
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: onSetUpRooms,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Set up rooms & beds'),
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppUIConstants.surfaceMuted,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppUIConstants.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppUIConstants.bodySm)),
        ],
      ),
    );
  }
}

// ===========================================================================
// Collapsed summary (after a bed is chosen)
// ===========================================================================

class _CollapsedSelectionSummary extends StatelessWidget {
  const _CollapsedSelectionSummary({
    required this.label,
    required this.onChangeSelection,
    this.roomLabel,
    this.rent,
  });

  final String label;
  final String? roomLabel;
  final double? rent;
  final VoidCallback onChangeSelection;

  @override
  Widget build(BuildContext context) {
    final details = [
      if (roomLabel != null) roomLabel!,
      if (rent != null) '₹${rent!.toStringAsFixed(0)}/month',
    ].join(' · ');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppUIConstants.surface,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusLg),
        border: Border.all(
          color: AppUIConstants.primaryLight.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 56),
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: AppUIConstants.primary,
              borderRadius: BorderRadius.circular(AppUIConstants.radiusSm + 2),
            ),
            alignment: Alignment.center,
            child: const Icon(Icons.bed_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppUIConstants.bodyLg),
                const SizedBox(height: 2),
                Text(
                  details.isEmpty ? 'Bed selected' : details,
                  style: AppUIConstants.bodySm,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: onChangeSelection,
            icon: const Icon(Icons.swap_horiz_rounded, size: 16),
            label: const Text('Change'),
            style: TextButton.styleFrom(
              foregroundColor: AppUIConstants.primaryLight,
              textStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

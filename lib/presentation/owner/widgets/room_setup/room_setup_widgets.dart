import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/pg_bed.dart';
import '../../../../domain/entities/pg_room.dart';
import '../../../../domain/room_setup/room_group.dart';
import '../../../../domain/room_setup/room_sharing.dart';
import '../../../core/app_ui_constants.dart';
import '../../../core/widgets/premium_kit.dart';

/// Formats an amount as rupees with Indian digit grouping, e.g. ₹1,00,000.
String formatRupees(num value) {
  final digits = value.round().toString();
  if (digits.length <= 3) return '₹$digits';
  final last3 = digits.substring(digits.length - 3);
  var rest = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  while (rest.length > 2) {
    groups.insert(0, rest.substring(rest.length - 2));
    rest = rest.substring(0, rest.length - 2);
  }
  if (rest.isNotEmpty) groups.insert(0, rest);
  return '₹${groups.join(',')},$last3';
}

/// Grid of sharing types. Selecting one sets the bed count automatically.
class SharingTypeSelector extends StatelessWidget {
  const SharingTypeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final RoomSharingType? selected;
  final ValueChanged<RoomSharingType> onChanged;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final type in RoomSharingType.values)
              SizedBox(
                width: width,
                child: _SharingOption(
                  type: type,
                  selected: type == selected,
                  onTap: () => onChanged(type),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _SharingOption extends StatelessWidget {
  const _SharingOption({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final RoomSharingType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final beds = type.standardBedCount;
    final subtitle = beds == null
        ? 'Set your own beds'
        : '$beds ${beds == 1 ? 'bed' : 'beds'}';
    final fg = selected ? Colors.white : AppUIConstants.textPrimary;
    final sub = selected
        ? Colors.white.withValues(alpha: 0.85)
        : AppUIConstants.textSecondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppUIConstants.primary : AppUIConstants.surface,
            borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
            border: Border.all(
              color: selected ? AppUIConstants.primary : AppUIConstants.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      type.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(subtitle, style: TextStyle(fontSize: 11, color: sub)),
                  ],
                ),
              ),
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One saved room group, with edit and delete actions.
class RoomGroupCard extends StatelessWidget {
  const RoomGroupCard({
    super.key,
    required this.index,
    required this.group,
    required this.isEditing,
    required this.onEdit,
    required this.onDelete,
  });

  final int index;
  final RoomGroup group;
  final bool isEditing;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final beds = group.sharing.bedsPerRoom;
    return PremiumCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      glow: isEditing ? AppUIConstants.primaryLight : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Group $index', style: AppUIConstants.caption),
                const SizedBox(height: 2),
                Text(
                  'Rooms: ${group.roomNumbers.join(', ')}',
                  style: AppUIConstants.bodyLg,
                ),
                const SizedBox(height: 4),
                Text(
                  '${group.sharing.label} · $beds ${beds == 1 ? 'bed' : 'beds'} per room',
                  style: AppUIConstants.bodySm,
                ),
                Text(
                  '${formatRupees(group.rentPerBed)} per bed',
                  style: AppUIConstants.bodySm,
                ),
                const SizedBox(height: 8),
                Text(
                  '${group.roomCount} ${group.roomCount == 1 ? 'Room' : 'Rooms'} · '
                  '${group.bedCount} ${group.bedCount == 1 ? 'Bed' : 'Beds'}',
                  style: AppUIConstants.labelMd,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit group',
            onPressed: onEdit,
            icon: const Icon(Icons.edit_rounded, size: 20),
            color: AppUIConstants.primaryLight,
          ),
          IconButton(
            tooltip: 'Delete group',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
            color: AppUIConstants.error,
          ),
        ],
      ),
    );
  }
}

/// Room numbers typed or generated for a group, each with a remove button.
/// Removing one edits the list in the form.
class RoomNumberChips extends StatelessWidget {
  const RoomNumberChips({
    super.key,
    required this.roomNumbers,
    required this.onRemove,
  });

  final List<String> roomNumbers;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    if (roomNumbers.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final number in roomNumbers)
          Chip(
            label: Text(number, style: const TextStyle(fontSize: 12)),
            onDeleted: () => onRemove(number),
            deleteIconColor: AppUIConstants.textSecondary,
            backgroundColor: AppUIConstants.primarySoft,
            side: BorderSide.none,
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
      ],
    );
  }
}

/// One-tap rent amounts, so the owner rarely has to type the rent.
class RentPresets extends StatelessWidget {
  const RentPresets({
    super.key,
    required this.amounts,
    required this.selected,
    required this.onSelected,
  });

  final List<int> amounts;
  final int? selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final amount in amounts)
          ChoiceChip(
            label: Text(formatRupees(amount)),
            selected: selected == amount,
            onSelected: (_) => onSelected(amount),
            selectedColor: AppUIConstants.primary,
            labelStyle: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected == amount
                  ? Colors.white
                  : AppUIConstants.textPrimary,
            ),
            side: BorderSide(color: AppUIConstants.border),
            showCheckmark: false,
          ),
      ],
    );
  }
}

/// Live totals for the group being typed, so the owner sees what it adds
/// before saving.
class GroupPreviewLine extends StatelessWidget {
  const GroupPreviewLine({
    super.key,
    required this.rooms,
    required this.bedsPerRoom,
    required this.rent,
  });

  final int rooms;
  final int? bedsPerRoom;
  final double? rent;

  @override
  Widget build(BuildContext context) {
    final beds = bedsPerRoom == null ? 0 : rooms * bedsPerRoom!;
    final ready = rooms > 0 && beds > 0 && rent != null && rent! > 0;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppUIConstants.surfaceMuted,
        borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
      ),
      child: Text(
        ready
            ? '$rooms ${rooms == 1 ? 'room' : 'rooms'} · $beds '
                  '${beds == 1 ? 'bed' : 'beds'} · up to '
                  '${formatRupees(beds * rent!)}/month at full occupancy'
            : 'Add room numbers, a sharing type and rent to see the totals.',
        style: AppUIConstants.bodySm,
      ),
    );
  }
}

/// A room already saved for the PG, with its beds, rent and room actions.
class SavedRoomCard extends StatelessWidget {
  const SavedRoomCard({
    super.key,
    required this.room,
    required this.beds,
    required this.statusOf,
    required this.onEdit,
    required this.onDelete,
    required this.onBedTap,
  });

  final PgRoom room;
  final List<PgBed> beds;

  /// Vacant, Occupied or Reserved for a bed id.
  final String Function(String bedId) statusOf;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<PgBed> onBedTap;

  @override
  Widget build(BuildContext context) {
    final rents = beds.map((b) => b.monthlyRent).whereType<double>().toSet();
    final rentText = rents.isEmpty
        ? 'Rent not set'
        : rents.length == 1
        ? '${formatRupees(rents.first)} per bed'
        : '${formatRupees(rents.reduce((a, b) => a < b ? a : b))}'
              ' – ${formatRupees(rents.reduce((a, b) => a > b ? a : b))}'
              ' per bed';
    final count = beds.length;

    return PremiumCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppUIConstants.primarySoft,
                  borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
                ),
                child: Text(
                  room.roomNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppUIConstants.labelMd,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Room ${room.roomNumber} · ${room.sharingLabel}',
                      style: AppUIConstants.bodyLg,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$count ${count == 1 ? 'bed' : 'beds'} · $rentText',
                      style: AppUIConstants.bodySm,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<_RoomAction>(
                tooltip: 'Room options',
                icon: const Icon(
                  Icons.more_vert_rounded,
                  color: AppUIConstants.textSecondary,
                ),
                onSelected: (action) => switch (action) {
                  _RoomAction.edit => onEdit(),
                  _RoomAction.delete => onDelete(),
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _RoomAction.edit,
                    child: Text('Edit room'),
                  ),
                  PopupMenuItem(
                    value: _RoomAction.delete,
                    child: Text(
                      'Delete room',
                      style: TextStyle(color: AppUIConstants.error),
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (beds.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final bed in beds)
                  _BedChip(
                    label: 'Bed ${bed.bedNumber} · ${statusOf(bed.id)}',
                    status: statusOf(bed.id),
                    onTap: () => onBedTap(bed),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

enum _RoomAction { edit, delete }

class _BedChip extends StatelessWidget {
  const _BedChip({
    required this.label,
    required this.status,
    required this.onTap,
  });

  final String label;
  final String status;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Occupied' => AppUIConstants.primary,
      'Reserved' => AppUIConstants.warning,
      _ => AppUIConstants.success,
    };
    return ActionChip(
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      onPressed: onTap,
      avatar: Icon(Icons.bed_rounded, size: 14, color: color),
      backgroundColor: color.withValues(alpha: 0.08),
      side: BorderSide(color: color.withValues(alpha: 0.3)),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }
}

/// Live totals across all room groups.
class RoomSetupSummaryCard extends StatelessWidget {
  const RoomSetupSummaryCard({super.key, required this.summary});

  final RoomSetupSummary summary;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Summary', style: AppUIConstants.labelMd),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(label: 'Room groups', value: '${summary.groupCount}'),
              _Stat(label: 'Rooms', value: '${summary.roomCount}'),
              _Stat(label: 'Beds', value: '${summary.bedCount}'),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppUIConstants.primarySoft,
              borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Potential monthly rent', style: AppUIConstants.caption),
                const SizedBox(height: 2),
                Text(
                  formatRupees(summary.potentialMonthlyRent),
                  style: AppUIConstants.headingSm,
                ),
                const SizedBox(height: 4),
                Text(
                  'Assumes every bed is occupied (100% occupancy).',
                  style: AppUIConstants.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppUIConstants.headingSm),
          const SizedBox(height: 2),
          Text(label, style: AppUIConstants.caption),
        ],
      ),
    );
  }
}

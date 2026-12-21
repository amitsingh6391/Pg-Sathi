import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/app_ui_constants.dart';
import '../../../core/widgets/premium_kit.dart';
import '../../../../domain/entities/pg_bed.dart';
import '../../../../domain/entities/pg_room.dart';
import '../../../../domain/usecases/get_occupied_beds.dart';
import 'resident_status.dart';

/// Bed map grouped by room. Every bed of every room is shown, coloured by the
/// status of the stay on it (matched by bedId). Tapping an occupied bed opens
/// the resident; tapping a vacant bed calls [onVacantTap].
class BedMap extends StatelessWidget {
  const BedMap({
    super.key,
    required this.rooms,
    required this.beds,
    required this.residents,
    required this.onResidentTap,
    required this.onVacantTap,
  });

  final List<PgRoom> rooms;
  final List<PgBed> beds;
  final List<OccupiedBedInfo> residents;
  final void Function(OccupiedBedInfo resident) onResidentTap;
  final void Function(PgBed bed) onVacantTap;

  @override
  Widget build(BuildContext context) {
    final activeBeds = beds.where((bed) => bed.isActive).toList();
    if (rooms.isEmpty || activeBeds.isEmpty) return const SizedBox.shrink();

    // Worst status wins when a bed has several stays.
    final byBedId = <String, OccupiedBedInfo>{};
    for (final resident in residents) {
      final existing = byBedId[resident.bedId];
      if (existing == null ||
          residentStatusOf(resident).index > residentStatusOf(existing).index) {
        byBedId[resident.bedId] = resident;
      }
    }

    final sortedRooms = [...rooms]
      ..sort((a, b) => a.roomNumber.compareTo(b.roomNumber));

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: PremiumCard(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PremiumSectionHeader('Bed map'),
            const _Legend(),
            const SizedBox(height: 12),
            for (final room in sortedRooms) ...[
              _RoomBeds(
                room: room,
                beds: activeBeds.where((bed) => bed.roomId == room.id).toList()
                  ..sort(_compareBedNumbers),
                byBedId: byBedId,
                onResidentTap: onResidentTap,
                onVacantTap: onVacantTap,
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

/// Orders bed numbers numerically when they are numbers (2 before 10).
int _compareBedNumbers(PgBed a, PgBed b) {
  final na = int.tryParse(a.bedNumber);
  final nb = int.tryParse(b.bedNumber);
  if (na != null && nb != null) return na.compareTo(nb);
  return a.bedNumber.compareTo(b.bedNumber);
}

class _RoomBeds extends StatelessWidget {
  const _RoomBeds({
    required this.room,
    required this.beds,
    required this.byBedId,
    required this.onResidentTap,
    required this.onVacantTap,
  });

  final PgRoom room;
  final List<PgBed> beds;
  final Map<String, OccupiedBedInfo> byBedId;
  final void Function(OccupiedBedInfo resident) onResidentTap;
  final void Function(PgBed bed) onVacantTap;

  @override
  Widget build(BuildContext context) {
    if (beds.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6, top: 2),
          child: Text(
            'Room ${room.roomNumber}  ·  ${room.sharingLabel}',
            style: AppUIConstants.caption,
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final bed in beds)
              _BedChip(
                bedNumber: bed.bedNumber,
                resident: byBedId[bed.id],
                onTap: () {
                  HapticFeedback.selectionClick();
                  final resident = byBedId[bed.id];
                  if (resident != null) {
                    onResidentTap(resident);
                  } else {
                    onVacantTap(bed);
                  }
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _BedChip extends StatelessWidget {
  const _BedChip({
    required this.bedNumber,
    required this.resident,
    required this.onTap,
  });

  final String bedNumber;
  final OccupiedBedInfo? resident;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = resident == null ? null : residentStatusOf(resident!);
    final color = status?.color;
    return Semantics(
      label: resident == null
          ? 'Bed $bedNumber vacant'
          : 'Bed $bedNumber, ${resident!.displayName}, ${status!.label}',
      button: true,
      child: Material(
        color: color == null
            ? Colors.transparent
            : color.withValues(
                alpha: status == ResidentStatus.occupied ? 0.28 : 0.22,
              ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUIConstants.radiusSm),
          side: BorderSide(
            color: color?.withValues(alpha: 0.8) ?? AppUIConstants.border,
            width: color == null ? 1 : 1.2,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppUIConstants.radiusSm),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.bed_rounded,
                  size: 14,
                  color: color ?? AppUIConstants.textTertiary,
                ),
                const SizedBox(height: 1),
                Text(
                  bedNumber,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: color ?? AppUIConstants.textTertiary,
                  ),
                ),
              ],
            ),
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
    Widget item(Color c, String label, {bool outline = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: outline ? Colors.transparent : c,
            borderRadius: BorderRadius.circular(3),
            border: outline ? Border.all(color: c) : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: AppUIConstants.caption),
      ],
    );
    return Wrap(
      spacing: 14,
      runSpacing: 6,
      children: [
        item(ResidentStatus.occupied.color, 'Occupied'),
        item(ResidentStatus.due.color, 'Due / reserved'),
        item(ResidentStatus.expiring.color, 'Expiring'),
        item(ResidentStatus.expired.color, 'Expired'),
        item(AppUIConstants.textTertiary, 'Vacant', outline: true),
      ],
    );
  }
}

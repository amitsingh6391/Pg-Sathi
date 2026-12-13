import 'package:material_ui/material_ui.dart';

import '../../core/app_ui_constants.dart';

/// Bed overview hero for the owner dashboard: occupancy at a glance on the
/// brand gradient, a segmented bar, and three tappable stat columns.
class SeatStatsCard extends StatelessWidget {
  const SeatStatsCard({
    super.key,
    required this.availableSeats,
    required this.pendingSeats,
    required this.occupiedSeats,
    this.flexibleStudents = 0,
    this.onTap,
    this.onAvailableTap,
    this.isLocked = false,
    this.onLockedTap,
    this.footer,
  });

  final int availableSeats;
  final int pendingSeats;
  final int occupiedSeats;

  /// Students sitting in flexible (non-fixed) slots. Shown as an extra stat
  /// column only when greater than zero - they don't consume seats.
  final int flexibleStudents;
  final VoidCallback? onTap;

  /// Tapping the "Available" column specifically (e.g. to start assigning a
  /// member). Falls back to [onTap] when null.
  final VoidCallback? onAvailableTap;
  final bool isLocked;
  final VoidCallback? onLockedTap;

  /// Shown below the stats; hidden while locked.
  final Widget? footer;

  int get totalSeats => availableSeats + pendingSeats + occupiedSeats;

  int get _filledPercent =>
      totalSeats == 0 ? 0 : ((occupiedSeats / totalSeats) * 100).round();

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppUIConstants.radiusXl);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isLocked ? onLockedTap : onTap,
        borderRadius: radius,
        child: Stack(
          children: [
            Container(
              decoration: BoxDecoration(
                gradient: isLocked ? null : AppUIConstants.brandGradient,
                color: isLocked ? AppUIConstants.surfaceMuted : null,
                borderRadius: radius,
                boxShadow: isLocked
                    ? null
                    : [
                        BoxShadow(
                          color: AppUIConstants.primary.withValues(alpha: 0.22),
                          blurRadius: 24,
                          offset: const Offset(0, 12),
                        ),
                      ],
              ),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _header()),
                      if (totalSeats > 0) _FilledChip(percent: _filledPercent),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _SegmentedBar(
                    occupied: occupiedSeats,
                    pending: pendingSeats,
                    available: availableSeats,
                    dimmed: isLocked,
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _StatColumn(
                          value: occupiedSeats,
                          label: 'Occupied',
                          dot: Colors.white,
                          isLocked: isLocked,
                        ),
                      ),
                      Expanded(
                        child: _StatColumn(
                          value: pendingSeats,
                          label: 'Pending',
                          dot: AppUIConstants.premiumGold,
                          isLocked: isLocked,
                        ),
                      ),
                      Expanded(
                        child: _StatColumn(
                          value: availableSeats,
                          label: 'Available',
                          dot: AppUIConstants.successOnDark,
                          isLocked: isLocked,
                          onTap: isLocked ? null : (onAvailableTap ?? onTap),
                        ),
                      ),
                      if (flexibleStudents > 0)
                        Expanded(
                          child: _StatColumn(
                            value: flexibleStudents,
                            label: 'Flexible',
                            dot: AppUIConstants.premiumGold,
                            isLocked: isLocked,
                          ),
                        ),
                    ],
                  ),
                  if (footer != null && !isLocked) ...[
                    const SizedBox(height: 16),
                    footer!,
                  ],
                ],
              ),
            ),
            if (isLocked) _LockOverlay(radius: radius),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final muted = isLocked ? AppUIConstants.textTertiary : Colors.white;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BED OVERVIEW',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: muted.withValues(alpha: isLocked ? 1 : 0.7),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$totalSeats',
              style: AppUIConstants.statValue.copyWith(
                fontSize: 34,
                color: muted,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                'total beds',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: muted.withValues(alpha: 0.8),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FilledChip extends StatelessWidget {
  const _FilledChip({required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      ),
      child: Text(
        '$percent% filled',
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Occupied / pending / available as proportional segments.
class _SegmentedBar extends StatelessWidget {
  const _SegmentedBar({
    required this.occupied,
    required this.pending,
    required this.available,
    required this.dimmed,
  });

  final int occupied;
  final int pending;
  final int available;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final total = occupied + pending + available;
    final track = dimmed
        ? AppUIConstants.border
        : Colors.white.withValues(alpha: 0.18);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      child: SizedBox(
        width: double.infinity,
        height: 8,
        child: total == 0
            ? ColoredBox(color: track)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (occupied > 0)
                    Expanded(
                      flex: occupied,
                      child: ColoredBox(
                        color: dimmed ? AppUIConstants.disabled : Colors.white,
                      ),
                    ),
                  if (pending > 0)
                    Expanded(
                      flex: pending,
                      child: ColoredBox(
                        color: dimmed
                            ? AppUIConstants.disabled
                            : AppUIConstants.premiumGold,
                      ),
                    ),
                  if (available > 0)
                    Expanded(
                      flex: available,
                      child: ColoredBox(
                        color: dimmed
                            ? AppUIConstants.border
                            : AppUIConstants.successOnDark,
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.value,
    required this.label,
    required this.dot,
    required this.isLocked,
    this.onTap,
  });

  final int value;
  final String label;
  final Color dot;
  final bool isLocked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = isLocked ? AppUIConstants.textSecondary : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$value',
              style: AppUIConstants.headingMd.copyWith(
                color: fg,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: isLocked ? AppUIConstants.disabled : dot,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: fg.withValues(alpha: isLocked ? 1 : 0.78),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LockOverlay extends StatelessWidget {
  const _LockOverlay({required this.radius});

  final BorderRadius radius;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: AppUIConstants.surface.withValues(alpha: 0.6),
          borderRadius: radius,
        ),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: AppUIConstants.surface,
              borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
              border: Border.all(color: AppUIConstants.border),
              boxShadow: [AppUIConstants.shadowMd],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_rounded,
                  size: 16,
                  color: AppUIConstants.warning,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    'Subscribe to unlock',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppUIConstants.labelMd.copyWith(
                      color: AppUIConstants.textPrimary,
                    ),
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

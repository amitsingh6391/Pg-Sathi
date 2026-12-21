import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/library_summary.dart';
import '../../../core/app_ui_constants.dart';

/// Pill-style selectable chip used by the library filters.
class AdminFilterChip extends StatelessWidget {
  const AdminFilterChip({
    super.key,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppUIConstants.spacingMd,
          vertical: AppUIConstants.spacingSm,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppUIConstants.primary : AppUIConstants.surface,
          borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
          border: Border.all(
            color: isSelected ? AppUIConstants.primary : AppUIConstants.border,
          ),
        ),
        child: Text(
          label,
          style: AppUIConstants.bodySm.copyWith(
            color: isSelected ? Colors.white : AppUIConstants.textPrimary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

/// Search field shared by the libraries and pending-owners views.
class LibrarySearchField extends StatelessWidget {
  const LibrarySearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppUIConstants.radiusMd),
      borderSide: BorderSide(color: AppUIConstants.border),
    );

    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: controller.text.isNotEmpty
            ? IconButton(icon: const Icon(Icons.clear_rounded), onPressed: onClear)
            : null,
        border: border,
        enabledBorder: border,
        contentPadding: const EdgeInsets.symmetric(vertical: 0),
      ),
    );
  }
}

/// Total / seats / average occupancy summary chips.
class LibraryStatsRow extends StatelessWidget {
  const LibraryStatsRow({super.key, required this.libraries});

  final List<LibrarySummary> libraries;

  @override
  Widget build(BuildContext context) {
    final totalSeats = libraries.fold(0, (sum, l) => sum + l.totalSeats);
    final avgOccupancy = libraries.isEmpty
        ? 0
        : (libraries.fold(0.0, (sum, l) => sum + l.occupancyPercent) /
                  libraries.length)
              .round();

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _StatChip(label: 'Total', value: '${libraries.length}'),
          const SizedBox(width: AppUIConstants.spacingSm),
          _StatChip(label: 'Seats', value: '$totalSeats'),
          const SizedBox(width: AppUIConstants.spacingSm),
          _StatChip(
            label: 'Avg occupancy',
            value: '$avgOccupancy%',
            color: AppUIConstants.accent,
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppUIConstants.primary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppUIConstants.spacingMd,
        vertical: AppUIConstants.spacingXs,
      ),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppUIConstants.radiusFull),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: AppUIConstants.bodyMd.copyWith(
              color: c,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: AppUIConstants.spacingXs),
          Text(label, style: AppUIConstants.caption.copyWith(color: c)),
        ],
      ),
    );
  }
}

/// Horizontal expiry filter: All / ≤7 / ≤15 / ≤30 days / Expired.
class ExpiryFilterRow extends StatelessWidget {
  const ExpiryFilterRow({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  /// `null` = all, `-1` = expired, otherwise max days remaining.
  final int? selected;
  final ValueChanged<int?> onSelected;

  static const _options = <(String, int?)>[
    ('All', null),
    ('≤ 7 days', 7),
    ('≤ 15 days', 15),
    ('≤ 30 days', 30),
    ('Expired', -1),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (label, value) in _options) ...[
            AdminFilterChip(
              label: label,
              isSelected: selected == value,
              onTap: () => onSelected(value),
            ),
            const SizedBox(width: AppUIConstants.spacingXs),
          ],
        ],
      ),
    );
  }
}

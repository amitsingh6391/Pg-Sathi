import 'package:material_ui/material_ui.dart';

import '../../cubit/admin_revenue_cubit.dart';

/// Chooses how many recent months the monthly charts cover.
class RevenueRangeSelector extends StatelessWidget {
  const RevenueRangeSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final RevenueRange selected;
  final ValueChanged<RevenueRange> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<RevenueRange>(
      showSelectedIcon: false,
      style: const ButtonStyle(visualDensity: VisualDensity.compact),
      segments: [
        for (final range in RevenueRange.values)
          ButtonSegment(value: range, label: Text(range.label)),
      ],
      selected: {selected},
      onSelectionChanged: (s) => onChanged(s.first),
    );
  }
}

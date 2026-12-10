import 'package:material_ui/material_ui.dart';

import '../../../core/app_ui_constants.dart';
import '../../cubit/admin_analytics_cubit.dart';
import 'library_filter_header.dart';

/// Scrollable filter chips for owner interest, each showing its owner count.
class OwnerInterestFilterRow extends StatelessWidget {
  const OwnerInterestFilterRow({
    super.key,
    required this.selected,
    required this.countFor,
    required this.onSelected,
  });

  final OwnerInterestFilter selected;
  final int Function(OwnerInterestFilter filter) countFor;
  final ValueChanged<OwnerInterestFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final filter in OwnerInterestFilter.values) ...[
            AdminFilterChip(
              label: '${filter.label} (${countFor(filter)})',
              isSelected: filter == selected,
              onTap: () => onSelected(filter),
            ),
            const SizedBox(width: AppUIConstants.spacingXs),
          ],
        ],
      ),
    );
  }
}

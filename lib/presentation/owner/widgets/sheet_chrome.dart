import 'package:material_ui/material_ui.dart';

import '../../core/app_ui_constants.dart';

/// Grab handle drawn at the top of owner bottom sheets. Shared so every sheet
/// shows the same centred pill in the same place.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key, this.margin});

  /// Optional spacing around the pill (kept per-sheet to preserve layout).
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: margin,
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppUIConstants.border,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

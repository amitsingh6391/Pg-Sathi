import 'package:material_ui/material_ui.dart';

import '../../core/app_ui_constants.dart';
import '../utils/follow_up_date_utils.dart';

/// Pill showing the call-back date of a note. Tap to change it, or clear it.
/// Turns red once the date has passed.
class FollowUpDatePicker extends StatelessWidget {
  const FollowUpDatePicker({
    super.key,
    required this.date,
    required this.onChanged,
  });

  final DateTime? date;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final due = date;
    final color = due != null && FollowUpDateUtils.isOverdue(due)
        ? AppUIConstants.error
        : AppUIConstants.primary;

    return GestureDetector(
      onTap: () async {
        final picked = await FollowUpDateUtils.pick(context, initial: due);
        if (picked != null) onChanged(picked);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.phone_callback_rounded, size: 14, color: color),
            const SizedBox(width: 4),
            Text(
              due == null
                  ? 'Set call date'
                  : 'Call ${FollowUpDateUtils.format(due)}',
              style: AppUIConstants.caption.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (due != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () => onChanged(null),
                child: Icon(Icons.close_rounded, size: 14, color: color),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

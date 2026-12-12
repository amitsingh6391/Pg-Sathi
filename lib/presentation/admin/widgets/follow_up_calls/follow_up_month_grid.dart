import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../core/app_ui_constants.dart';
import '../../utils/follow_up_date_utils.dart';

/// Month calendar showing how many owner calls are due on each day.
class FollowUpMonthGrid extends StatelessWidget {
  const FollowUpMonthGrid({
    super.key,
    required this.month,
    required this.selectedDay,
    required this.countOn,
    required this.onDaySelected,
    required this.onMonthChanged,
  });

  /// First day of the month shown.
  final DateTime month;
  final DateTime selectedDay;
  final int Function(DateTime day) countOn;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<DateTime> onMonthChanged;

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  Widget build(BuildContext context) {
    final leadingBlanks = month.weekday - 1;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final today = FollowUpDateUtils.dayStart(DateTime.now());

    return Padding(
      padding: const EdgeInsets.all(AppUIConstants.spacingMd),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month - 1)),
              ),
              Expanded(
                child: Text(
                  DateFormat('MMMM yyyy').format(month),
                  textAlign: TextAlign.center,
                  style: AppUIConstants.bodyLg.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppUIConstants.textPrimary,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                onPressed: () =>
                    onMonthChanged(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          Row(
            children: [
              for (final weekday in _weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      weekday,
                      style: AppUIConstants.caption.copyWith(
                        color: AppUIConstants.textTertiary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1,
            ),
            itemBuilder: (_, index) {
              if (index < leadingBlanks) return const SizedBox.shrink();
              final day = DateTime(
                month.year,
                month.month,
                index - leadingBlanks + 1,
              );
              return _DayCell(
                day: day,
                count: countOn(day),
                isToday: day == today,
                isSelected: day == FollowUpDateUtils.dayStart(selectedDay),
                onTap: () => onDaySelected(day),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.count,
    required this.isToday,
    required this.isSelected,
    required this.onTap,
  });

  final DateTime day;
  final int count;
  final bool isToday;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasCalls = count > 0;
    final foreground = isSelected ? Colors.white : AppUIConstants.textPrimary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: isSelected
              ? AppUIConstants.primary
              : hasCalls
              ? AppUIConstants.primary.withValues(alpha: 0.08)
              : null,
          borderRadius: BorderRadius.circular(8),
          border: isToday && !isSelected
              ? Border.all(color: AppUIConstants.primary)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style: AppUIConstants.caption.copyWith(
                color: foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (hasCalls)
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppUIConstants.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

/// Date helpers for owner follow-up calls.
class FollowUpDateUtils {
  FollowUpDateUtils._();

  /// Local midnight of [date]'s day.
  static DateTime dayStart(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Whether the follow-up day is before today.
  static bool isOverdue(DateTime date) =>
      dayStart(date).isBefore(dayStart(DateTime.now()));

  static String format(DateTime date) => DateFormat('d MMM yyyy').format(date);

  /// Opens a date picker that allows picking up to a year back for overdue calls.
  static Future<DateTime?> pick(BuildContext context, {DateTime? initial}) {
    final today = dayStart(DateTime.now());
    final earliest = today.subtract(const Duration(days: 365));
    final selected = initial ?? today;
    return showDatePicker(
      context: context,
      initialDate: selected.isBefore(earliest) ? earliest : selected,
      firstDate: earliest,
      lastDate: today.add(const Duration(days: 730)),
    );
  }
}

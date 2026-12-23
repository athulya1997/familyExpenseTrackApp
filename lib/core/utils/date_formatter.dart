import 'package:intl/intl.dart';

/// Enforces DD/MM/YYYY date formatting and 12-hour time formatting across the app.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _dateTimeFormat = DateFormat('dd/MM/yyyy, hh:mm a');
  static final DateFormat _monthYearFormat = DateFormat('MMM yyyy');
  static final DateFormat _shortDayMonthFormat = DateFormat('dd MMM');

  /// Formats date as DD/MM/YYYY (e.g. 15/12/2026).
  static String formatDate(DateTime dt) => _dateFormat.format(dt);

  /// Formats time in 12-hour format (e.g. 02:35 PM).
  static String formatTime(DateTime dt) => _timeFormat.format(dt);

  /// Formats date and 12-hour time (e.g. 15/12/2026, 02:35 PM).
  static String formatDateTime(DateTime dt) => _dateTimeFormat.format(dt);

  /// Formats month and year (e.g. Dec 2026).
  static String formatMonthYear(DateTime dt) => _monthYearFormat.format(dt);

  /// Formats short day and month (e.g. 15 Dec).
  static String formatShortDayMonth(DateTime dt) =>
      _shortDayMonthFormat.format(dt);

  /// Friendly relative date label while keeping DD/MM/YYYY for older dates.
  static String formatRelativeDate(DateTime dt, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final target = DateTime(dt.year, dt.month, dt.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    return formatDate(dt);
  }
}

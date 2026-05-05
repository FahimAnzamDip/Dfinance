import 'package:intl/intl.dart';

class DateHelper {
  DateHelper._();

  static String todayIso() {
    return DateFormat('yyyy-MM-dd').format(DateTime.now());
  }

  static String currentTimeHm() {
    return DateFormat('HH:mm').format(DateTime.now());
  }

  static String formatDisplayDate(String isoDate) {
    final today = todayIso();
    final yesterday =
        DateFormat('yyyy-MM-dd')
            .format(DateTime.now().subtract(const Duration(days: 1)));

    if (isoDate == today) return 'Today';
    if (isoDate == yesterday) return 'Yesterday';

    try {
      final dt = DateFormat('yyyy-MM-dd').parse(isoDate);
      return DateFormat('MMM d, yyyy').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  static String startOfCurrentMonthIso() {
    final now = DateTime.now();
    return DateFormat('yyyy-MM-dd').format(DateTime(now.year, now.month, 1));
  }

  static String endOfCurrentMonthIso() {
    final now = DateTime.now();
    final lastDay = DateTime(now.year, now.month + 1, 0);
    return DateFormat('yyyy-MM-dd').format(lastDay);
  }

  static String addFrequencyToDate(String isoDate, String frequency) {
    try {
      final dt = DateFormat('yyyy-MM-dd').parse(isoDate);
      DateTime next;
      switch (frequency) {
        case 'daily':
          next = dt.add(const Duration(days: 1));
          break;
        case 'weekly':
          next = dt.add(const Duration(days: 7));
          break;
        case 'monthly':
          next = DateTime(dt.year, dt.month + 1, dt.day);
          break;
        case 'yearly':
          next = DateTime(dt.year + 1, dt.month, dt.day);
          break;
        default:
          next = dt;
      }
      return DateFormat('yyyy-MM-dd').format(next);
    } catch (_) {
      return isoDate;
    }
  }

  static bool isOverdue(String dueDate) {
    try {
      final due = DateFormat('yyyy-MM-dd').parse(dueDate);
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      return due.isBefore(todayDate);
    } catch (_) {
      return false;
    }
  }

  static bool isToday(String isoDate) {
    return isoDate == todayIso();
  }

  static String formatTime(String? time) {
    if (time == null || time.isEmpty) return '';
    try {
      final dt = DateFormat('HH:mm').parse(time);
      return DateFormat('h:mm a').format(dt);
    } catch (_) {
      return time;
    }
  }

  /// Returns list of last N days as ISO date strings (ascending).
  static List<String> lastNDays(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) {
      final d = now.subtract(Duration(days: n - 1 - i));
      return DateFormat('yyyy-MM-dd').format(d);
    });
  }

  /// Short label like "May 2"
  static String shortLabel(String isoDate) {
    try {
      final dt = DateFormat('yyyy-MM-dd').parse(isoDate);
      return DateFormat('MMM d').format(dt);
    } catch (_) {
      return isoDate;
    }
  }
}

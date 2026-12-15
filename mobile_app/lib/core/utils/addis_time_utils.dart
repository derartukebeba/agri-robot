import 'package:intl/intl.dart';

/// Fixed timezone utilities for Africa/Addis_Ababa (EAT, UTC+03:00, no DST).
class AddisTimeUtils {
  AddisTimeUtils._();

  static const Duration offset = Duration(hours: 3);

  /// Converts any [DateTime] (treated as UTC when not flagged local, or converted
  /// via `.toUtc()`) into wall-clock fields representing Addis Ababa time.
  static DateTime toAddisWallClock(DateTime dt) {
    final utc = dt.isUtc ? dt : dt.toUtc();
    return utc.add(offset);
  }

  /// Interprets wall-clock year/month/day/hour/minute in Addis Ababa and converts
  /// to a UTC [DateTime].
  static DateTime addisWallClockToUtc({
    required int year,
    required int month,
    required int day,
    required int hour,
    required int minute,
  }) {
    return DateTime.utc(year, month, day, hour, minute).subtract(offset);
  }

  /// Current wall-clock time in Addis Ababa.
  static DateTime nowAddis([DateTime? nowUtc]) {
    final utc = (nowUtc ?? DateTime.now().toUtc());
    return utc.add(offset);
  }

  /// Parses `"HH:mm"` and shifts it by +3h from UTC to Addis local `"HH:mm"`.
  static String utcTimeStringToAddis(String utcTimeStr) {
    final parsed = parseHourMinute(utcTimeStr);
    if (parsed == null) return utcTimeStr;
    final totalMinutes = (parsed.hour * 60 + parsed.minute + 180) % (24 * 60);
    return formatHourMinute(totalMinutes ~/ 60, totalMinutes % 60);
  }

  /// Converts a local Addis `"HH:mm"` string into UTC `"HH:mm"`.
  static String addisTimeStringToUtc(String addisTimeStr) {
    final parsed = parseHourMinute(addisTimeStr);
    if (parsed == null) return addisTimeStr;
    final totalMinutes =
        (parsed.hour * 60 + parsed.minute - 180 + 24 * 60) % (24 * 60);
    return formatHourMinute(totalMinutes ~/ 60, totalMinutes % 60);
  }

  /// Shifts a `"YYYY-MM-DD"` + `"HH:mm"` pair stored in UTC into Addis wall-clock
  /// date and time strings.
  static ({String date, String time}) utcDateAndTimeToAddis(
    String? utcDate,
    String utcTime,
  ) {
    final t = parseHourMinute(utcTime);
    if (t == null) {
      return (date: utcDate ?? '', time: utcTime);
    }
    if (utcDate != null && utcDate.isNotEmpty) {
      final d = DateTime.tryParse('${utcDate}T00:00:00Z');
      if (d != null) {
        final addisDt = DateTime.utc(d.year, d.month, d.day, t.hour, t.minute)
            .add(offset);
        return (
          date: DateFormat('yyyy-MM-dd').format(addisDt),
          time: formatHourMinute(addisDt.hour, addisDt.minute),
        );
      }
    }
    return (date: utcDate ?? '', time: utcTimeStringToAddis(utcTime));
  }

  /// Shifts an Addis local `"YYYY-MM-DD"` + `"HH:mm"` pair into UTC date and time.
  static ({String date, String time}) addisDateAndTimeToUtc(
    String addisDate,
    String addisTime,
  ) {
    final t = parseHourMinute(addisTime);
    final d = DateTime.tryParse('${addisDate}T00:00:00Z');
    if (t == null || d == null) {
      return (date: addisDate, time: addisTimeStringToUtc(addisTime));
    }
    final utcDt =
        DateTime.utc(d.year, d.month, d.day, t.hour, t.minute).subtract(offset);
    return (
      date: DateFormat('yyyy-MM-dd').format(utcDt),
      time: formatHourMinute(utcDt.hour, utcDt.minute),
    );
  }

  static ({int hour, int minute})? parseHourMinute(String value) {
    final parts = value.split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return (hour: h, minute: m);
  }

  static String formatHourMinute(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  /// Formats a UTC [DateTime] into readable Addis local time such as
  /// `"Today 06:30"`, `"Tomorrow 06:30"`, or `"Dec 20, 06:30"`.
  static String formatRelativeAddis(DateTime? utcDt, {DateTime? nowUtc}) {
    if (utcDt == null) return 'Not scheduled';
    final local = toAddisWallClock(utcDt);
    final nowLocal = nowAddis(nowUtc);

    final localDay = DateTime.utc(local.year, local.month, local.day);
    final todayDay = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
    final diffDays = localDay.difference(todayDay).inDays;

    final timePart = DateFormat('HH:mm').format(local);
    if (diffDays == 0) return 'Today $timePart';
    if (diffDays == 1) return 'Tomorrow $timePart';
    if (diffDays == -1) return 'Yesterday $timePart';
    return '${DateFormat('MMM d').format(local)}, $timePart';
  }
}

import '../../../core/utils/addis_time_utils.dart';
import '../models/schedule_model.dart';

class ScheduleDraft {
  const ScheduleDraft({
    this.editingId,
    required this.name,
    required this.deviceId,
    required this.missionId,
    required this.repeat,
    required this.localHour,
    required this.localMinute,
    this.localWeekdays = const [],
    this.localDate,
  });

  final int? editingId;
  final String name;
  final String? deviceId;
  final int? missionId;
  final ScheduleRepeat repeat;
  final int localHour;
  final int localMinute;

  /// Weekday indices `[0..6]`, Monday = 0, expressed in Addis local time.
  final List<int> localWeekdays;

  /// Calendar date for `once` schedules in Addis local time (only Y/M/D used).
  final DateTime? localDate;
}

class ScheduleValidationResult {
  const ScheduleValidationResult({
    this.error,
    this.overlapWarning,
  });

  final String? error;
  final String? overlapWarning;

  bool get isValid => error == null;
}

/// Pure-Dart validation and overlap detection for robot schedules.
class ScheduleValidator {
  ScheduleValidator._();

  static const Duration overlapWindow = Duration(hours: 2);

  /// Validates required fields, future one-time date/time, weekly weekday count,
  /// and detects any enabled schedule for the same robot within ±2 hours.
  static ScheduleValidationResult validate(
    ScheduleDraft draft,
    List<ScheduleModel> existing, {
    DateTime? nowUtc,
  }) {
    if (draft.name.trim().isEmpty) {
      return const ScheduleValidationResult(error: 'Enter a schedule name.');
    }
    if (draft.deviceId == null || draft.deviceId!.trim().isEmpty) {
      return const ScheduleValidationResult(error: 'Select a robot.');
    }
    if (draft.missionId == null) {
      return const ScheduleValidationResult(error: 'Select a mission.');
    }

    if (draft.repeat == ScheduleRepeat.once) {
      final date = draft.localDate;
      if (date == null) {
        return const ScheduleValidationResult(
          error: 'Select a date for a one-time schedule.',
        );
      }
      final targetUtc = AddisTimeUtils.addisWallClockToUtc(
        year: date.year,
        month: date.month,
        day: date.day,
        hour: draft.localHour,
        minute: draft.localMinute,
      );
      final referenceNow = (nowUtc ?? DateTime.now().toUtc());
      if (!targetUtc.isAfter(referenceNow)) {
        return const ScheduleValidationResult(
          error: 'One-time schedule must be in the future.',
        );
      }
    }

    if (draft.repeat == ScheduleRepeat.weekly && draft.localWeekdays.isEmpty) {
      return const ScheduleValidationResult(
        error: 'Select at least one weekday.',
      );
    }

    final warning = findOverlapWarning(draft, existing);
    return ScheduleValidationResult(overlapWarning: warning);
  }

  /// Checks whether any other enabled schedule on the same robot can fire within
  /// 2 hours of [draft].
  static String? findOverlapWarning(
    ScheduleDraft draft,
    List<ScheduleModel> existing,
  ) {
    if (draft.deviceId == null) return null;
    final draftMinutes = draft.localHour * 60 + draft.localMinute;

    for (final other in existing) {
      if (other.id == draft.editingId) continue;
      if (!other.enabled) continue;
      if (other.deviceId != draft.deviceId) continue;

      final parsedOther = AddisTimeUtils.parseHourMinute(other.localTime);
      if (parsedOther == null) continue;
      final otherMinutes = parsedOther.hour * 60 + parsedOther.minute;

      if (!_sharesPotentialDay(draft, other)) continue;

      final diff = _circularMinuteDiff(draftMinutes, otherMinutes);
      if (diff < overlapWindow.inMinutes) {
        return 'Overlaps within 2 hours of "${other.name}" (${other.localTime}) on this robot.';
      }
    }
    return null;
  }

  static bool _sharesPotentialDay(ScheduleDraft draft, ScheduleModel other) {
    if (draft.repeat == ScheduleRepeat.daily ||
        other.repeat == ScheduleRepeat.daily) {
      return true;
    }

    if (draft.repeat == ScheduleRepeat.once &&
        other.repeat == ScheduleRepeat.once) {
      final d = draft.localDate;
      final otherDate = other.localDate;
      if (d == null || otherDate == null) return true;
      final dStr =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return dStr == otherDate;
    }

    if (draft.repeat == ScheduleRepeat.weekly &&
        other.repeat == ScheduleRepeat.weekly) {
      final otherDays = other.localWeekdays.toSet();
      return draft.localWeekdays.any(otherDays.contains);
    }

    if (draft.repeat == ScheduleRepeat.once &&
        other.repeat == ScheduleRepeat.weekly) {
      final d = draft.localDate;
      if (d == null) return true;
      final mondayZero = d.weekday - 1; // DateTime.weekday: Mon=1..Sun=7
      return other.localWeekdays.contains(mondayZero);
    }

    if (draft.repeat == ScheduleRepeat.weekly &&
        other.repeat == ScheduleRepeat.once) {
      final otherDateStr = other.localDate;
      if (otherDateStr == null) return true;
      final otherDt = DateTime.tryParse(otherDateStr);
      if (otherDt == null) return true;
      final mondayZero = otherDt.weekday - 1;
      return draft.localWeekdays.contains(mondayZero);
    }

    return true;
  }

  static int _circularMinuteDiff(int a, int b) {
    final raw = (a - b).abs();
    const dayMinutes = 24 * 60;
    return raw <= dayMinutes - raw ? raw : dayMinutes - raw;
  }

  /// Builds the human-readable preview sentence shown in the schedule editor.
  static String buildPreviewSentence({
    required String missionName,
    required String robotName,
    required ScheduleRepeat repeat,
    required String localTime,
    required List<int> localWeekdays,
    DateTime? localDate,
  }) {
    final mName = missionName.isEmpty ? 'selected mission' : missionName;
    final rName = robotName.isEmpty ? 'selected robot' : robotName;
    switch (repeat) {
      case ScheduleRepeat.once:
        final dateStr = localDate == null
            ? 'the selected date'
            : '${localDate.year}-${localDate.month.toString().padLeft(2, '0')}-${localDate.day.toString().padLeft(2, '0')}';
        return 'Run $mName with $rName once on $dateStr at $localTime.';
      case ScheduleRepeat.daily:
        return 'Run $mName with $rName every day at $localTime.';
      case ScheduleRepeat.weekly:
        final sorted = [...localWeekdays]..sort();
        final dayNames = sorted
            .where((d) => d >= 0 && d < 7)
            .map((d) => ScheduleModel.fullWeekdayNames[d])
            .toList();
        final daysPhrase = switch (dayNames.length) {
          0 => 'selected weekdays',
          1 => dayNames.first,
          2 => '${dayNames[0]} and ${dayNames[1]}',
          _ => '${dayNames.sublist(0, dayNames.length - 1).join(', ')}, and ${dayNames.last}',
        };
        return 'Run $mName with $rName every $daysPhrase at $localTime.';
    }
  }
}

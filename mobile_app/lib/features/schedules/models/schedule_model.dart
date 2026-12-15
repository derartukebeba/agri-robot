import '../../../core/utils/addis_time_utils.dart';

enum ScheduleRepeat {
  once('once', 'Once'),
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly');

  const ScheduleRepeat(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ScheduleRepeat fromApi(String? raw) {
    for (final v in values) {
      if (v.apiValue == raw) return v;
    }
    return ScheduleRepeat.once;
  }
}

enum ScheduleRunStatus {
  started('started', 'Started'),
  completed('completed', 'Completed'),
  skipped('skipped', 'Skipped'),
  failed('failed', 'Failed'),
  unknown('unknown', 'Unknown');

  const ScheduleRunStatus(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static ScheduleRunStatus fromApi(String? raw) {
    if (raw == null || raw.isEmpty) return ScheduleRunStatus.unknown;
    for (final s in values) {
      if (s.apiValue == raw) return s;
    }
    return ScheduleRunStatus.unknown;
  }
}

class ScheduleModel {
  const ScheduleModel({
    required this.id,
    required this.deviceId,
    required this.missionId,
    required this.name,
    required this.repeat,
    required this.startTimeUtc,
    required this.weekdays,
    required this.startDateUtc,
    required this.enabled,
    this.nextRunAtUtc,
    this.lastRunStatus,
  });

  final int id;
  final String deviceId;
  final int missionId;
  final String name;
  final ScheduleRepeat repeat;

  /// Stored in backend UTC `"HH:mm"`.
  final String startTimeUtc;

  /// Backend weekday indices `[0..6]` where `Monday = 0`.
  final List<int> weekdays;

  /// Optional `"YYYY-MM-DD"` in UTC.
  final String? startDateUtc;
  final bool enabled;
  final DateTime? nextRunAtUtc;
  final ScheduleRunStatus? lastRunStatus;

  /// Local Africa/Addis_Ababa time `"HH:mm"`.
  String get localTime {
    if (repeat == ScheduleRepeat.once &&
        startDateUtc != null &&
        startDateUtc!.isNotEmpty) {
      return AddisTimeUtils.utcDateAndTimeToAddis(startDateUtc, startTimeUtc)
          .time;
    }
    return AddisTimeUtils.utcTimeStringToAddis(startTimeUtc);
  }

  /// Local Africa/Addis_Ababa date `"YYYY-MM-DD"` when applicable.
  String? get localDate {
    if (startDateUtc == null || startDateUtc!.isEmpty) return null;
    return AddisTimeUtils.utcDateAndTimeToAddis(startDateUtc, startTimeUtc)
        .date;
  }

  /// Weekdays shifted when crossing midnight between UTC and EAT (UTC+3).
  List<int> get localWeekdays {
    final parsed = AddisTimeUtils.parseHourMinute(startTimeUtc);
    if (parsed == null) return weekdays;
    final dayShift = (parsed.hour + 3) >= 24 ? 1 : 0;
    if (dayShift == 0) return weekdays;
    return weekdays.map((w) => (w + dayShift) % 7).toList()..sort();
  }

  static const List<String> shortWeekdayNames = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> fullWeekdayNames = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  String repeatSummary() {
    final time = localTime;
    switch (repeat) {
      case ScheduleRepeat.once:
        final date = localDate ?? '';
        return date.isEmpty ? 'Once at $time' : 'Once on $date $time';
      case ScheduleRepeat.daily:
        return 'Daily $time';
      case ScheduleRepeat.weekly:
        final days = localWeekdays
            .where((d) => d >= 0 && d < 7)
            .map((d) => shortWeekdayNames[d])
            .join(', ');
        if (days.isEmpty) return 'Weekly $time';
        return 'Every $days $time';
    }
  }

  factory ScheduleModel.fromJson(Map<String, dynamic> json) {
    final rawWeekdays = (json['weekdays'] as List<dynamic>? ?? const []);
    return ScheduleModel(
      id: (json['id'] as num).toInt(),
      deviceId: (json['device_id'] ?? '').toString(),
      missionId: (json['mission_id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      repeat: ScheduleRepeat.fromApi(json['repeat']?.toString()),
      startTimeUtc: (json['start_time'] ?? '06:00').toString(),
      weekdays: rawWeekdays.map((e) => (e as num).toInt()).toList(),
      startDateUtc: json['start_date']?.toString(),
      enabled: json['enabled'] == true,
      nextRunAtUtc: json['next_run_at'] != null
          ? DateTime.tryParse(json['next_run_at'].toString())
          : null,
      lastRunStatus: json['last_run_status'] != null
          ? ScheduleRunStatus.fromApi(json['last_run_status'].toString())
          : null,
    );
  }
}

class ScheduleRunModel {
  const ScheduleRunModel({
    required this.id,
    required this.startedAt,
    required this.status,
    this.reason,
  });

  final int id;
  final DateTime startedAt;
  final ScheduleRunStatus status;
  final String? reason;

  factory ScheduleRunModel.fromJson(Map<String, dynamic> json) {
    return ScheduleRunModel(
      id: (json['id'] as num).toInt(),
      startedAt: DateTime.tryParse(json['started_at']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      status: ScheduleRunStatus.fromApi(json['status']?.toString()),
      reason: json['reason']?.toString(),
    );
  }
}

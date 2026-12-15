class NotificationSettings {
  const NotificationSettings({
    required this.alertsEnabled,
    required this.robotEventsEnabled,
    required this.quietHoursEnabled,
    required this.quietStart,
    required this.quietEnd,
  });

  final bool alertsEnabled;
  final bool robotEventsEnabled;
  final bool quietHoursEnabled;
  final String quietStart;
  final String quietEnd;

  factory NotificationSettings.fromJson(Map<String, dynamic> json) {
    return NotificationSettings(
      alertsEnabled: json['alerts_enabled'] as bool? ?? true,
      robotEventsEnabled: json['robot_events_enabled'] as bool? ?? true,
      quietHoursEnabled: json['quiet_hours_enabled'] as bool? ?? false,
      quietStart: json['quiet_start'] as String? ?? '22:00',
      quietEnd: json['quiet_end'] as String? ?? '06:00',
    );
  }

  Map<String, dynamic> toJson() => {
        'alerts_enabled': alertsEnabled,
        'robot_events_enabled': robotEventsEnabled,
        'quiet_hours_enabled': quietHoursEnabled,
        'quiet_start': quietStart,
        'quiet_end': quietEnd,
      };

  NotificationSettings copyWith({
    bool? alertsEnabled,
    bool? robotEventsEnabled,
    bool? quietHoursEnabled,
    String? quietStart,
    String? quietEnd,
  }) {
    return NotificationSettings(
      alertsEnabled: alertsEnabled ?? this.alertsEnabled,
      robotEventsEnabled: robotEventsEnabled ?? this.robotEventsEnabled,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietStart: quietStart ?? this.quietStart,
      quietEnd: quietEnd ?? this.quietEnd,
    );
  }
}

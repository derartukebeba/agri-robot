enum RobotMode {
  idle,
  auto,
  manual,
  returning,
  error,
  unknown;

  static RobotMode fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'idle':
        return RobotMode.idle;
      case 'auto':
        return RobotMode.auto;
      case 'manual':
        return RobotMode.manual;
      case 'returning':
        return RobotMode.returning;
      case 'error':
        return RobotMode.error;
      default:
        return RobotMode.unknown;
    }
  }

  String get label {
    switch (this) {
      case RobotMode.idle:
        return 'Idle';
      case RobotMode.auto:
        return 'Auto';
      case RobotMode.manual:
        return 'Manual';
      case RobotMode.returning:
        return 'Returning';
      case RobotMode.error:
        return 'Error';
      case RobotMode.unknown:
        return 'Unknown';
    }
  }
}

class RobotStatus {
  const RobotStatus({
    required this.deviceId,
    required this.online,
    this.lastSeen,
    required this.mode,
    required this.battery,
    this.lat,
    this.lon,
    this.currentTask,
  });

  final String deviceId;
  final bool online;
  final DateTime? lastSeen;
  final RobotMode mode;
  final double battery;
  final double? lat;
  final double? lon;
  final String? currentTask;

  bool get isIdle => mode == RobotMode.idle && (currentTask == null || currentTask!.isEmpty);

  bool get isRunning =>
      mode == RobotMode.auto ||
      mode == RobotMode.returning ||
      (currentTask != null && currentTask!.isNotEmpty);

  bool isStale({DateTime? now}) {
    if (lastSeen == null) return true;
    final current = now ?? DateTime.now();
    return current.difference(lastSeen!.toLocal()).inSeconds > 60;
  }

  bool isEffectiveOnline({DateTime? now}) {
    return online && !isStale(now: now);
  }

  RobotStatus copyWith({
    bool? online,
    DateTime? lastSeen,
    RobotMode? mode,
    double? battery,
    double? lat,
    double? lon,
    String? currentTask,
  }) {
    return RobotStatus(
      deviceId: deviceId,
      online: online ?? this.online,
      lastSeen: lastSeen ?? this.lastSeen,
      mode: mode ?? this.mode,
      battery: battery ?? this.battery,
      lat: lat ?? this.lat,
      lon: lon ?? this.lon,
      currentTask: currentTask ?? this.currentTask,
    );
  }

  factory RobotStatus.fromJson(Map<String, dynamic> json) {
    final rawLastSeen = json['last_seen'] as String?;
    return RobotStatus(
      deviceId: json['device_id'] as String,
      online: json['online'] as bool? ?? false,
      lastSeen: rawLastSeen != null ? DateTime.tryParse(rawLastSeen) : null,
      mode: RobotMode.fromString(json['mode'] as String?),
      battery: (json['battery'] as num?)?.toDouble() ?? 0.0,
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      currentTask: json['current_task'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'device_id': deviceId,
        'online': online,
        if (lastSeen != null) 'last_seen': lastSeen!.toUtc().toIso8601String(),
        'mode': mode.name,
        'battery': battery,
        if (lat != null) 'lat': lat,
        if (lon != null) 'lon': lon,
        if (currentTask != null) 'current_task': currentTask,
      };
}

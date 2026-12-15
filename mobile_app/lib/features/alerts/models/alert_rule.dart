class AlertRule {
  const AlertRule({
    required this.id,
    required this.deviceId,
    required this.metric,
    required this.operator,
    required this.threshold,
    required this.enabled,
  });

  final int id;
  final String deviceId;
  final String metric;
  final String operator;
  final double threshold;
  final bool enabled;

  AlertRule copyWith({
    bool? enabled,
    double? threshold,
  }) {
    return AlertRule(
      id: id,
      deviceId: deviceId,
      metric: metric,
      operator: operator,
      threshold: threshold ?? this.threshold,
      enabled: enabled ?? this.enabled,
    );
  }

  factory AlertRule.fromJson(Map<String, dynamic> json) {
    return AlertRule(
      id: (json['id'] as num).toInt(),
      deviceId: json['device_id'] as String,
      metric: json['metric'] as String,
      operator: json['operator'] as String,
      threshold: (json['threshold'] as num).toDouble(),
      enabled: json['enabled'] as bool? ?? true,
    );
  }
}

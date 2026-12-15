class AlertItem {
  const AlertItem({
    required this.id,
    required this.deviceId,
    required this.message,
    required this.value,
    required this.createdAt,
    required this.acknowledged,
  });

  final int id;
  final String deviceId;
  final String message;
  final double value;
  final DateTime createdAt;
  final bool acknowledged;

  AlertItem copyWith({bool? acknowledged}) {
    return AlertItem(
      id: id,
      deviceId: deviceId,
      message: message,
      value: value,
      createdAt: createdAt,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }

  factory AlertItem.fromJson(Map<String, dynamic> json) {
    return AlertItem(
      id: (json['id'] as num).toInt(),
      deviceId: json['device_id'] as String,
      message: json['message'] as String,
      value: (json['value'] as num).toDouble(),
      createdAt: DateTime.parse(json['created_at'] as String),
      acknowledged: json['acknowledged'] as bool? ?? false,
    );
  }
}

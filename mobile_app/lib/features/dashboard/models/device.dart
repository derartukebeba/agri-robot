class Device {
  const Device({
    required this.id,
    required this.deviceId,
    required this.name,
    required this.kind,
    this.fieldName,
    required this.online,
    this.lastSeen,
  });

  final int id;
  final String deviceId;
  final String name;
  final String kind;
  final String? fieldName;
  final bool online;
  final DateTime? lastSeen;

  bool get isSoilNode => kind == 'soil_node';

  factory Device.fromJson(Map<String, dynamic> json) {
    final rawLastSeen = json['last_seen'] as String?;
    return Device(
      id: (json['id'] as num).toInt(),
      deviceId: json['device_id'] as String,
      name: json['name'] as String,
      kind: json['kind'] as String? ?? 'soil_node',
      fieldName: json['field_name'] as String?,
      online: json['online'] as bool? ?? false,
      lastSeen: rawLastSeen != null ? DateTime.tryParse(rawLastSeen) : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'device_id': deviceId,
        'name': name,
        'kind': kind,
        if (fieldName != null) 'field_name': fieldName,
        'online': online,
        if (lastSeen != null) 'last_seen': lastSeen!.toUtc().toIso8601String(),
      };
}

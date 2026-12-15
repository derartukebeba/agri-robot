class Device {
  const Device({
    required this.id,
    required this.deviceId,
    required this.name,
    required this.kind,
    this.fieldName,
    required this.online,
    this.lastSeen,
    this.lat,
    this.lon,
  });

  final int id;
  final String deviceId;
  final String name;
  final String kind;
  final String? fieldName;
  final bool online;
  final DateTime? lastSeen;
  final double? lat;
  final double? lon;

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
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
    );
  }
}

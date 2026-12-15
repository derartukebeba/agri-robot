import '../../../core/geo/geo_utils.dart';

enum MissionTaskType {
  monitor('monitor', 'Monitor', enabled: true),
  seed('seed', 'Seed', enabled: false),
  weed('weed', 'Weed', enabled: false),
  spray('spray', 'Spray', enabled: false);

  const MissionTaskType(
    this.apiValue,
    this.label, {
    required this.enabled,
  });

  final String apiValue;
  final String label;
  final bool enabled;

  static MissionTaskType fromApi(String? raw) {
    for (final t in values) {
      if (t.apiValue == raw) return t;
    }
    return MissionTaskType.monitor;
  }
}

class MissionModel {
  const MissionModel({
    required this.id,
    required this.name,
    required this.fieldId,
    required this.waypoints,
    required this.taskType,
  });

  final int id;
  final String name;
  final int fieldId;
  final List<GeoPoint> waypoints;
  final MissionTaskType taskType;

  factory MissionModel.fromJson(Map<String, dynamic> json) {
    final rawWaypoints = (json['waypoints'] as List<dynamic>? ?? const []);
    final waypoints = rawWaypoints
        .whereType<List<dynamic>>()
        .where((pair) => pair.length >= 2)
        .map(GeoPoint.fromList)
        .toList();
    return MissionModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      fieldId: (json['field_id'] as num).toInt(),
      waypoints: waypoints,
      taskType: MissionTaskType.fromApi(json['task_type']?.toString()),
    );
  }
}

class TrackPoint {
  const TrackPoint({
    required this.lat,
    required this.lon,
    this.ts,
  });

  final double lat;
  final double lon;
  final DateTime? ts;

  GeoPoint get geoPoint => GeoPoint(lat, lon);

  factory TrackPoint.fromJson(Map<String, dynamic> json) {
    return TrackPoint(
      lat: (json['lat'] as num).toDouble(),
      lon: (json['lon'] as num).toDouble(),
      ts: json['ts'] != null ? DateTime.tryParse(json['ts'].toString()) : null,
    );
  }
}

import '../../map/models/mission_model.dart';

class OperationLogModel {
  const OperationLogModel({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.lat,
    required this.lon,
    required this.ts,
    this.details,
  });

  final int id;
  final String deviceId;
  final MissionTaskType type;
  final double? lat;
  final double? lon;
  final DateTime ts;
  final String? details;

  factory OperationLogModel.fromJson(Map<String, dynamic> json) {
    return OperationLogModel(
      id: (json['id'] as num).toInt(),
      deviceId: (json['device_id'] ?? '').toString(),
      type: MissionTaskType.fromApi(json['type']?.toString()),
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      ts: DateTime.tryParse(json['ts']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      details: json['details']?.toString(),
    );
  }
}

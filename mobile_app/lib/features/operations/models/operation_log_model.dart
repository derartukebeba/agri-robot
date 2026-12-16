import '../../map/models/mission_model.dart';
import 'operation_details.dart';

class OperationLogModel {
  const OperationLogModel({
    required this.id,
    required this.deviceId,
    required this.type,
    required this.lat,
    required this.lon,
    required this.ts,
    this.details,
    this.rawDetails = const {},
    this.typedDetails = const UnknownDetails(),
  });

  final int id;
  final String deviceId;
  final MissionTaskType type;
  final double? lat;
  final double? lon;
  final DateTime ts;
  final String? details;
  final Map<String, dynamic> rawDetails;
  final OperationDetails typedDetails;

  String formattedSummary() {
    switch (typedDetails) {
      case MonitorDetails(:final readingsCount):
        if (readingsCount != null) {
          return '$readingsCount sensor readings collected';
        }
        return details?.isNotEmpty == true ? details! : 'Field monitoring pass';
      case SeedDetails(
          :final seedType,
          :final count,
          :final spacingCm,
          :final depthMm,
          :final hopperLevelPct,
        ):
        final parts = <String>[];
        if (count != null) parts.add('$count seeds');
        if (spacingCm != null) {
          parts.add('${spacingCm.toStringAsFixed(0)} cm spacing');
        }
        if (depthMm != null) {
          parts.add('${depthMm.toStringAsFixed(0)} mm depth');
        }
        if (seedType != null) parts.add(seedType);
        if (hopperLevelPct != null) {
          parts.add('hopper ${hopperLevelPct.toStringAsFixed(0)}%');
        }
        return parts.isEmpty ? 'Seeding event' : parts.join(', ');
      case WeedDetails(
          :final weedsDetected,
          :final weedsRemoved,
          :final method,
          :final avgConfidence,
        ):
        final parts = <String>[];
        if (weedsDetected != null) parts.add('$weedsDetected detected');
        if (weedsRemoved != null) parts.add('$weedsRemoved removed');
        var text = parts.isEmpty ? 'Weeding event' : parts.join(', ');
        if (avgConfidence != null) {
          final pct = avgConfidence <= 1.0
              ? (avgConfidence * 100).round()
              : avgConfidence.round();
          text += ' ($pct% confidence)';
        }
        if (method != null) text += ' • $method';
        return text;
      case SprayDetails(
          :final liquid,
          :final volumeMl,
          :final zoneId,
          :final trigger,
        ):
        final liquidLabel = liquid != null
            ? '${liquid[0].toUpperCase()}${liquid.substring(1)}'
            : 'Liquid';
        final parts = <String>[
          if (volumeMl != null)
            '$liquidLabel ${volumeMl.toStringAsFixed(0)} ml'
          else
            liquidLabel,
          if (zoneId != null) 'zone $zoneId',
          if (trigger != null)
            'triggered by ${trigger == 'ndvi' ? 'low NDVI' : trigger}',
        ];
        return parts.join(', ');
      case UnknownDetails():
        return details?.isNotEmpty == true ? details! : 'Operation recorded';
    }
  }

  factory OperationLogModel.fromJson(Map<String, dynamic> json) {
    final rawType = json['type']?.toString() ?? 'monitor';
    final rawDetails = json['details'];
    final mapDetails = OperationDetails.coerceMap(rawDetails);
    return OperationLogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      deviceId: (json['device_id'] ?? '').toString(),
      type: MissionTaskType.fromApi(rawType),
      lat: (json['lat'] as num?)?.toDouble(),
      lon: (json['lon'] as num?)?.toDouble(),
      ts: DateTime.tryParse(json['ts']?.toString() ?? '') ??
          DateTime.now().toUtc(),
      details: rawDetails is String ? rawDetails : null,
      rawDetails: mapDetails,
      typedDetails: OperationDetails.fromTypeAndJson(rawType, rawDetails),
    );
  }
}

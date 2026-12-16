import 'dart:convert';

sealed class OperationDetails {
  const OperationDetails();

  static OperationDetails fromTypeAndJson(String type, dynamic raw) {
    final map = _coerceMap(raw);
    switch (type.toLowerCase()) {
      case 'monitor':
        return MonitorDetails(
          readingsCount: _asInt(map['readings_count']),
        );
      case 'seed':
        return SeedDetails(
          seedType: _asString(map['seed_type']),
          count: _asInt(map['count']),
          spacingCm: _asDouble(map['spacing_cm']),
          depthMm: _asDouble(map['depth_mm']),
          hopperLevelPct: _asDouble(map['hopper_level_pct']),
        );
      case 'weed':
        return WeedDetails(
          weedsDetected: _asInt(map['weeds_detected']),
          weedsRemoved: _asInt(map['weeds_removed']),
          method: _asString(map['method']),
          avgConfidence: _asDouble(map['avg_confidence']),
        );
      case 'spray':
        return SprayDetails(
          liquid: _asString(map['liquid']),
          volumeMl: _asDouble(map['volume_ml']),
          zoneId: map['zone_id']?.toString(),
          trigger: _asString(map['trigger']),
        );
      default:
        return UnknownDetails(raw: map);
    }
  }

  static Map<String, dynamic> coerceMap(dynamic raw) => _coerceMap(raw);

  static Map<String, dynamic> _coerceMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    return const {};
  }

  static int? _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? double.tryParse(v)?.toInt();
    return null;
  }

  static double? _asDouble(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static String? _asString(dynamic v) {
    if (v == null) return null;
    final text = v.toString().trim();
    return text.isEmpty ? null : text;
  }
}

class MonitorDetails extends OperationDetails {
  const MonitorDetails({this.readingsCount});

  final int? readingsCount;
}

class SeedDetails extends OperationDetails {
  const SeedDetails({
    this.seedType,
    this.count,
    this.spacingCm,
    this.depthMm,
    this.hopperLevelPct,
  });

  final String? seedType;
  final int? count;
  final double? spacingCm;
  final double? depthMm;
  final double? hopperLevelPct;
}

class WeedDetails extends OperationDetails {
  const WeedDetails({
    this.weedsDetected,
    this.weedsRemoved,
    this.method,
    this.avgConfidence,
  });

  final int? weedsDetected;
  final int? weedsRemoved;
  final String? method;
  final double? avgConfidence;
}

class SprayDetails extends OperationDetails {
  const SprayDetails({
    this.liquid,
    this.volumeMl,
    this.zoneId,
    this.trigger,
  });

  final String? liquid;
  final double? volumeMl;
  final String? zoneId;
  final String? trigger;
}

class UnknownDetails extends OperationDetails {
  const UnknownDetails({this.raw = const {}});

  final Map<String, dynamic> raw;
}

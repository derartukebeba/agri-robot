import 'dart:convert';
import '../../features/alerts/models/alert_item.dart';
import '../../features/robot/models/robot_command.dart';

sealed class LiveEvent {
  const LiveEvent();

  static bool isPing(dynamic raw) {
    final map = _decodeMap(raw);
    return map != null && map['type'] == 'ping';
  }

  static LiveEvent? tryParse(dynamic raw) {
    final map = _decodeMap(raw);
    if (map == null) return null;

    final type = map['type'];
    if (type is! String) return null;

    try {
      switch (type) {
        case 'telemetry':
          final deviceId = map['device_id'];
          final data = map['data'];
          if (deviceId is! String || data is! Map) return null;
          return TelemetryEvent(
            deviceId: deviceId,
            data: Map<String, dynamic>.from(data),
            timestamp: _parseTimestamp(map['ts']),
          );
        case 'status':
          final deviceId = map['device_id'];
          final data = map['data'];
          if (deviceId is! String || data is! Map) return null;
          return StatusEvent(
            deviceId: deviceId,
            data: Map<String, dynamic>.from(data),
            timestamp: _parseTimestamp(map['ts']),
          );
        case 'alert':
          final data = map['data'];
          if (data is! Map) return null;
          return AlertEvent(
            alert: AlertItem.fromJson(Map<String, dynamic>.from(data)),
          );
        case 'command_update':
          final data = map['data'];
          if (data is! Map) return null;
          final cmdId = data['cmd_id'];
          final deviceId = data['device_id'];
          final status = data['status'];
          if (cmdId is! String || deviceId is! String || status is! String) {
            return null;
          }
          return CommandUpdateEvent(
            cmdId: cmdId,
            deviceId: deviceId,
            status: CommandStatus.fromString(status),
          );
        default:
          return null;
      }
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic>? _decodeMap(dynamic raw) {
    try {
      if (raw is String) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
        return null;
      }
      if (raw is Map) {
        return Map<String, dynamic>.from(raw);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static DateTime _parseTimestamp(dynamic raw) {
    if (raw is num) {
      final ms = raw > 1e12 ? raw.toInt() : (raw * 1000).toInt();
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toLocal();
    }
    if (raw is String) {
      return DateTime.tryParse(raw)?.toLocal() ?? DateTime.now();
    }
    return DateTime.now();
  }
}

class TelemetryEvent extends LiveEvent {
  const TelemetryEvent({
    required this.deviceId,
    required this.data,
    required this.timestamp,
  });

  final String deviceId;
  final Map<String, dynamic> data;
  final DateTime timestamp;
}

class StatusEvent extends LiveEvent {
  const StatusEvent({
    required this.deviceId,
    required this.data,
    required this.timestamp,
  });

  final String deviceId;
  final Map<String, dynamic> data;
  final DateTime timestamp;
}

class AlertEvent extends LiveEvent {
  const AlertEvent({required this.alert});

  final AlertItem alert;
}

class CommandUpdateEvent extends LiveEvent {
  const CommandUpdateEvent({
    required this.cmdId,
    required this.deviceId,
    required this.status,
  });

  final String cmdId;
  final String deviceId;
  final CommandStatus status;
}

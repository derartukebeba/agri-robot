import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/dashboard/models/device.dart';
import '../../features/dashboard/models/sensor_reading.dart';
import '../../features/robot/models/robot_status.dart';

enum DataFreshness {
  live,
  cached,
  none,
}

class CachedSensorSnapshot {
  const CachedSensorSnapshot({
    required this.deviceId,
    required this.reading,
    required this.updatedAt,
  });

  final String deviceId;
  final SensorReading reading;
  final DateTime updatedAt;
}

class CachedDevicesSnapshot {
  const CachedDevicesSnapshot({
    required this.devices,
    required this.updatedAt,
  });

  final List<Device> devices;
  final DateTime updatedAt;
}

class CachedRobotStatusSnapshot {
  const CachedRobotStatusSnapshot({
    required this.status,
    required this.updatedAt,
  });

  final RobotStatus status;
  final DateTime updatedAt;
}

/// Persists non-sensitive agricultural telemetry, device metadata, and
/// last-known robot status locally for offline display.
///
/// Auth tokens and credentials are never stored here (they remain in
/// [TokenStorage] / `FlutterSecureStorage`).
class OfflineCacheService {
  OfflineCacheService({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _devicesKey = 'offline_cache_devices_v1';
  static const String _sensorPrefix = 'offline_cache_sensor_v1_';
  static const String _robotPrefix = 'offline_cache_robot_v1_';

  final SharedPreferences? _prefs;
  final Map<String, CachedSensorSnapshot> _memorySensorCache = {};
  CachedDevicesSnapshot? _memoryDevicesCache;
  final Map<String, CachedRobotStatusSnapshot> _memoryRobotCache = {};

  Future<SharedPreferences?> _getPrefs() async {
    if (_prefs != null) return _prefs;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  /// Saves a valid [SensorReading] for [deviceId].
  ///
  /// Returns `false` and keeps any previous valid cache untouched if [reading]
  /// contains no valid finite sensor values or if the payload duplicates the
  /// most recently saved snapshot.
  Future<bool> saveSensorReading(
    String deviceId,
    SensorReading reading, {
    DateTime? timestamp,
  }) async {
    if (deviceId.trim().isEmpty || !reading.hasAnyValidValue) {
      return false;
    }

    final effectiveTime = (timestamp ?? DateTime.now()).toUtc();
    final existing = await readSensorReading(deviceId);
    if (existing != null &&
        existing.reading == reading &&
        !effectiveTime.isAfter(existing.updatedAt.toUtc())) {
      return false;
    }

    final snapshot = CachedSensorSnapshot(
      deviceId: deviceId,
      reading: reading,
      updatedAt: effectiveTime.toLocal(),
    );
    _memorySensorCache[deviceId] = snapshot;

    try {
      final prefs = await _getPrefs();
      if (prefs == null) return true;
      final payload = jsonEncode({
        'device_id': deviceId,
        'updated_at': effectiveTime.toIso8601String(),
        'reading': reading.toJson(),
      });
      await prefs.setString('$_sensorPrefix$deviceId', payload);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<CachedSensorSnapshot?> readSensorReading(String deviceId) async {
    final mem = _memorySensorCache[deviceId];
    if (mem != null) return mem;

    try {
      final prefs = await _getPrefs();
      final raw = prefs?.getString('$_sensorPrefix$deviceId');
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final readingMap = decoded['reading'];
      final updatedRaw = decoded['updated_at'] as String?;
      if (readingMap is! Map || updatedRaw == null) return null;

      final updatedAt = DateTime.tryParse(updatedRaw)?.toLocal();
      if (updatedAt == null) return null;

      final reading = SensorReading.fromJson(
        Map<String, dynamic>.from(readingMap),
      );
      if (!reading.hasAnyValidValue) return null;

      final snapshot = CachedSensorSnapshot(
        deviceId: deviceId,
        reading: reading,
        updatedAt: updatedAt,
      );
      _memorySensorCache[deviceId] = snapshot;
      return snapshot;
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveDevices(
    List<Device> devices, {
    DateTime? timestamp,
  }) async {
    final effectiveTime = (timestamp ?? DateTime.now()).toUtc();
    final snapshot = CachedDevicesSnapshot(
      devices: devices,
      updatedAt: effectiveTime.toLocal(),
    );
    _memoryDevicesCache = snapshot;

    try {
      final prefs = await _getPrefs();
      if (prefs == null) return true;
      final payload = jsonEncode({
        'updated_at': effectiveTime.toIso8601String(),
        'devices': devices.map((d) => d.toJson()).toList(),
      });
      await prefs.setString(_devicesKey, payload);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<CachedDevicesSnapshot?> readDevices() async {
    if (_memoryDevicesCache != null) return _memoryDevicesCache;

    try {
      final prefs = await _getPrefs();
      final raw = prefs?.getString(_devicesKey);
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final updatedRaw = decoded['updated_at'] as String?;
      final listRaw = decoded['devices'];
      if (updatedRaw == null || listRaw is! List) return null;

      final updatedAt = DateTime.tryParse(updatedRaw)?.toLocal();
      if (updatedAt == null) return null;

      final devices = listRaw
          .whereType<Map>()
          .map((e) => Device.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      final snapshot = CachedDevicesSnapshot(
        devices: devices,
        updatedAt: updatedAt,
      );
      _memoryDevicesCache = snapshot;
      return snapshot;
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveRobotStatus(
    String deviceId,
    RobotStatus status, {
    DateTime? timestamp,
  }) async {
    if (deviceId.trim().isEmpty) return false;
    final effectiveTime = (timestamp ?? status.lastSeen ?? DateTime.now()).toUtc();

    final snapshot = CachedRobotStatusSnapshot(
      status: status,
      updatedAt: effectiveTime.toLocal(),
    );
    _memoryRobotCache[deviceId] = snapshot;

    try {
      final prefs = await _getPrefs();
      if (prefs == null) return true;
      final payload = jsonEncode({
        'updated_at': effectiveTime.toIso8601String(),
        'status': status.toJson(),
      });
      await prefs.setString('$_robotPrefix$deviceId', payload);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Clears cached devices, sensors, and robot status on logout/account switch.
  Future<void> clearAll() async {
    _memorySensorCache.clear();
    _memoryDevicesCache = null;
    _memoryRobotCache.clear();
    try {
      final prefs = await _getPrefs();
      if (prefs == null) return;
      final keysToRemove = prefs
          .getKeys()
          .where(
            (k) =>
                k == _devicesKey ||
                k.startsWith(_sensorPrefix) ||
                k.startsWith(_robotPrefix),
          )
          .toList();
      for (final key in keysToRemove) {
        await prefs.remove(key);
      }
    } catch (_) {}
  }

  Future<CachedRobotStatusSnapshot?> readRobotStatus(String deviceId) async {
    final mem = _memoryRobotCache[deviceId];
    if (mem != null) {
      return CachedRobotStatusSnapshot(
        status: mem.status.copyWith(online: false),
        updatedAt: mem.updatedAt,
      );
    }

    try {
      final prefs = await _getPrefs();
      final raw = prefs?.getString('$_robotPrefix$deviceId');
      if (raw == null || raw.isEmpty) return null;

      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;

      final updatedRaw = decoded['updated_at'] as String?;
      final statusRaw = decoded['status'];
      if (updatedRaw == null || statusRaw is! Map) return null;

      final updatedAt = DateTime.tryParse(updatedRaw)?.toLocal();
      if (updatedAt == null) return null;

      final parsed = RobotStatus.fromJson(Map<String, dynamic>.from(statusRaw));
      // Safety rule: cached robot status must NEVER report the robot as online.
      final safeCachedStatus = parsed.copyWith(online: false);

      final snapshot = CachedRobotStatusSnapshot(
        status: safeCachedStatus,
        updatedAt: updatedAt,
      );
      _memoryRobotCache[deviceId] = snapshot;
      return snapshot;
    } catch (_) {
      return null;
    }
  }
}

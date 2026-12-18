import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/alerts/alerts_controller.dart';
import '../features/auth/auth_controller.dart';
import '../features/dashboard/models/device.dart';
import '../features/dashboard/models/sensor_reading.dart';
import '../features/dashboard/models/series_point.dart';
import '../features/robot/models/robot_command.dart';
import '../features/robot/models/robot_status.dart';
import 'api_client.dart';
import 'config.dart';
import 'live/live_event.dart';
import 'live/live_service.dart';
import 'network/connectivity_service.dart';
import 'push/push_service.dart';
import 'storage/offline_cache_service.dart';
import 'storage/token_storage.dart';

enum SensorSyncStatus { idle, syncing, synced, offlineCached, error }

class SensorSyncState {
  const SensorSyncState({
    this.status = SensorSyncStatus.idle,
    this.freshness = DataFreshness.none,
    this.lastUpdatedAt,
    this.errorMessage,
  });

  final SensorSyncStatus status;
  final DataFreshness freshness;
  final DateTime? lastUpdatedAt;
  final String? errorMessage;

  SensorSyncState copyWith({
    SensorSyncStatus? status,
    DataFreshness? freshness,
    DateTime? lastUpdatedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SensorSyncState(
      status: status ?? this.status,
      freshness: freshness ?? this.freshness,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final tokenStorageProvider = Provider<TokenStorage>((_) => const TokenStorage());

final offlineCacheServiceProvider = Provider<OfflineCacheService>(
  (_) => OfflineCacheService(),
);

final connectivityServiceProvider = Provider<ConnectivityService>(
  (_) => ConnectivityService(),
);

final connectivityStatusProvider = StreamProvider<bool>((ref) async* {
  final service = ref.read(connectivityServiceProvider);
  yield await service.checkOnline();
  yield* service.onStatusChanged;
});

final networkReachableProvider = StateProvider<bool>((_) => true);

final isOfflineProvider = Provider<bool>((ref) {
  final hasTransport = ref.watch(connectivityStatusProvider).valueOrNull ?? true;
  if (!hasTransport) return true;
  final reachable = ref.watch(networkReachableProvider);
  return !reachable;
});

final devicesFreshnessProvider = StateProvider<DataFreshness>(
  (_) => DataFreshness.none,
);

final devicesLastUpdatedProvider = StateProvider<DateTime?>((_) => null);

final deviceFreshnessProvider = StateProvider.family<DataFreshness, String>(
  (_, __) => DataFreshness.none,
);

final sensorSyncStateProvider =
    StateProvider.family<SensorSyncState, String>(
  (_, __) => const SensorSyncState(),
);

final serverUrlProvider = StateNotifierProvider<ServerUrlNotifier, String>(
  (ref) => ServerUrlNotifier(ref),
);

class ServerUrlNotifier extends StateNotifier<String> {
  ServerUrlNotifier(this._ref) : super(AppConfig.apiBase) {
    _loadSaved();
  }

  final Ref _ref;

  Future<void> _loadSaved() async {
    try {
      final saved = await _ref.read(tokenStorageProvider).readServerUrl();
      if (!mounted || saved == null || saved.trim().isEmpty) return;
      final normalized = kIsWeb && saved.contains('10.0.2.2')
          ? AppConfig.apiBase
          : _normalize(saved);
      state = normalized;
    } catch (_) {}
  }

  Future<void> setServerUrl(String url) async {
    final normalized = _normalize(url);
    await _ref.read(tokenStorageProvider).saveServerUrl(normalized);
    if (mounted) state = normalized;
  }

  static String _normalize(String url) {
    var normalized = url.trim().replaceAll(RegExp(r'/+$'), '');
    return normalized.replaceFirst(RegExp(r'/api/v1/?$'), '');
  }
}

final apiProvider = Provider<ApiClient>((ref) {
  final client = ApiClient(
    ref.read(tokenStorageProvider),
    onUnauthorized: () {
      ref.read(authControllerProvider.notifier).forceLogout();
    },
  );
  client.setBaseUrl(ref.read(serverUrlProvider));
  ref.listen<String>(serverUrlProvider, (_, next) {
    client.setBaseUrl(next);
  });
  return client;
});

final liveServiceProvider = Provider<LiveService>((ref) {
  final service = LiveService(
    tokenStorage: ref.read(tokenStorageProvider),
    wsBaseUrl: AppConfig.wsUrlFor(ref.read(serverUrlProvider)),
    onUnauthorized: () {
      ref.read(authControllerProvider.notifier).forceLogout();
    },
    onReconnected: () {
      Future.microtask(() {
        ref.read(networkReachableProvider.notifier).state = true;
      });
      ref.invalidate(devicesProvider);
      ref.read(alertsControllerProvider.notifier).refresh();
    },
  );
  ref.listen<String>(serverUrlProvider, (_, next) {
    service.setWsBaseUrl(AppConfig.wsUrlFor(next));
  });
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

final pushStateProvider = StateNotifierProvider<PushStateNotifier, PushState>(
  (ref) => PushStateNotifier(),
);

class PushStateNotifier extends StateNotifier<PushState> {
  PushStateNotifier() : super(const PushState());

  void update(PushState next) {
    if (mounted) state = next;
  }
}

final pushServiceProvider = Provider<PushService>((ref) {
  final service = PushService(
    storage: ref.read(tokenStorageProvider),
    apiClient: ref.read(apiProvider),
    onStateChanged: (next) {
      Future.microtask(() {
        ref.read(pushStateProvider.notifier).update(next);
      });
    },
  );
  ref.onDispose(() {
    service.dispose();
  });
  return service;
});

final liveEventsProvider = StreamProvider<LiveEvent>((ref) {
  return ref.read(liveServiceProvider).events;
});

final connectionStateProvider = StreamProvider<LiveConnectionState>((ref) async* {
  final service = ref.read(liveServiceProvider);
  yield service.currentState;
  yield* service.connectionStates;
});

final deviceLastUpdatedProvider = StateProvider.family<DateTime?, String>((ref, id) => null);

final devicesProvider = FutureProvider<List<Device>>((ref) async {
  final cache = ref.read(offlineCacheServiceProvider);
  try {
    final list = await ref.read(apiProvider).devices();
    final now = DateTime.now();
    await cache.saveDevices(list, timestamp: now);
    Future.microtask(() {
      ref.read(networkReachableProvider.notifier).state = true;
      ref.read(devicesFreshnessProvider.notifier).state = DataFreshness.live;
      ref.read(devicesLastUpdatedProvider.notifier).state = now;
    });
    for (final d in list) {
      if (d.lastSeen != null) {
        final current = ref.read(deviceLastUpdatedProvider(d.deviceId));
        if (current == null || d.lastSeen!.isAfter(current)) {
          Future.microtask(() {
            ref.read(deviceLastUpdatedProvider(d.deviceId).notifier).state = d.lastSeen;
          });
        }
      }
    }
    return list;
  } catch (_) {
    final cached = await cache.readDevices();
    Future.microtask(() {
      ref.read(networkReachableProvider.notifier).state = false;
    });
    if (cached != null) {
      Future.microtask(() {
        ref.read(devicesFreshnessProvider.notifier).state = DataFreshness.cached;
        ref.read(devicesLastUpdatedProvider.notifier).state = cached.updatedAt;
      });
      return cached.devices;
    }
    rethrow;
  }
});

final alertsProvider = alertsControllerProvider;
final unreadAlertCountProvider = unacknowledgedAlertCountProvider;

final latestProvider =
    StateNotifierProvider.family<LatestReadingNotifier, AsyncValue<SensorReading>, String>(
  (ref, deviceId) => LatestReadingNotifier(ref, deviceId),
);

class LatestReadingNotifier extends StateNotifier<AsyncValue<SensorReading>> {
  LatestReadingNotifier(this._ref, this.deviceId) : super(const AsyncValue.loading()) {
    _listenLive();
    refresh();
  }

  final Ref _ref;
  final String deviceId;

  void _listenLive() {
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is TelemetryEvent && event.deviceId == deviceId) {
        applyTelemetry(event.data, event.timestamp);
      }
    });
  }

  Future<void> refresh() async {
    final cache = _ref.read(offlineCacheServiceProvider);
    _setSyncState(
      status: SensorSyncStatus.syncing,
      clearError: true,
    );

    if (!state.hasValue) {
      final warmCached = await cache.readSensorReading(deviceId);
      if (!mounted) return;
      if (warmCached != null && warmCached.reading.hasAnyValidValue) {
        state = AsyncValue.data(warmCached.reading);
        _updateFreshness(DataFreshness.cached, warmCached.updatedAt);
      }
    }

    try {
      final reading = await _ref.read(apiProvider).latest(deviceId);
      if (!mounted) return;

      if (!reading.hasAnyValidValue) {
        // Never overwrite valid cached readings with an empty/invalid response.
        final cached = await cache.readSensorReading(deviceId);
        if (!mounted) return;
        if (cached != null && cached.reading.hasAnyValidValue) {
          state = AsyncValue.data(cached.reading);
          _updateFreshness(DataFreshness.cached, cached.updatedAt);
          _setSyncState(
            status: SensorSyncStatus.offlineCached,
            freshness: DataFreshness.cached,
            lastUpdatedAt: cached.updatedAt,
          );
          return;
        }
      }

      final now = DateTime.now();
      state = AsyncValue.data(reading);
      _ref.read(networkReachableProvider.notifier).state = true;
      _updateFreshness(DataFreshness.live, now);
      if (reading.hasAnyValidValue) {
        await cache.saveSensorReading(deviceId, reading, timestamp: now);
      }
      _setSyncState(
        status: SensorSyncStatus.synced,
        freshness: DataFreshness.live,
        lastUpdatedAt: now,
        clearError: true,
      );
    } catch (e, st) {
      if (!mounted) return;
      _ref.read(networkReachableProvider.notifier).state = false;
      final cached = await cache.readSensorReading(deviceId);
      if (!mounted) return;

      if (cached != null && cached.reading.hasAnyValidValue) {
        state = AsyncValue.data(cached.reading);
        _updateFreshness(DataFreshness.cached, cached.updatedAt);
        _setSyncState(
          status: SensorSyncStatus.offlineCached,
          freshness: DataFreshness.cached,
          lastUpdatedAt: cached.updatedAt,
          errorMessage: e.toString(),
        );
      } else {
        state = AsyncValue.error(e, st);
        _setSyncState(
          status: SensorSyncStatus.error,
          freshness: DataFreshness.none,
          errorMessage: e.toString(),
        );
      }
    }
  }

  void applyTelemetry(Map<String, dynamic> data, DateTime timestamp) {
    final base = state.valueOrNull ?? const SensorReading();
    final merged = base.mergeFromJson(data);
    if (!merged.hasAnyValidValue) {
      return;
    }
    state = AsyncValue.data(merged);
    _ref.read(networkReachableProvider.notifier).state = true;
    _updateFreshness(DataFreshness.live, timestamp);
    _setSyncState(
      status: SensorSyncStatus.synced,
      freshness: DataFreshness.live,
      lastUpdatedAt: timestamp,
      clearError: true,
    );
    unawaited(
      _ref.read(offlineCacheServiceProvider).saveSensorReading(
            deviceId,
            merged,
            timestamp: timestamp,
          ),
    );
  }

  void _updateFreshness(DataFreshness freshness, DateTime timestamp) {
    Future.microtask(() {
      if (!mounted) return;
      _ref.read(deviceFreshnessProvider(deviceId).notifier).state = freshness;
      _ref.read(deviceLastUpdatedProvider(deviceId).notifier).state = timestamp;
    });
  }

  void _setSyncState({
    SensorSyncStatus? status,
    DataFreshness? freshness,
    DateTime? lastUpdatedAt,
    String? errorMessage,
    bool clearError = false,
  }) {
    Future.microtask(() {
      if (!mounted) return;
      final prev = _ref.read(sensorSyncStateProvider(deviceId));
      _ref.read(sensorSyncStateProvider(deviceId).notifier).state = prev.copyWith(
        status: status,
        freshness: freshness,
        lastUpdatedAt: lastUpdatedAt,
        errorMessage: errorMessage,
        clearError: clearError,
      );
    });
  }
}

final seriesProvider = StateNotifierProvider.autoDispose
    .family<SeriesNotifier, AsyncValue<List<SeriesPoint>>, (String, String, String)>(
  (ref, args) => SeriesNotifier(ref, args.$1, args.$2, args.$3),
);

class SeriesNotifier extends StateNotifier<AsyncValue<List<SeriesPoint>>> {
  SeriesNotifier(this._ref, this.deviceId, this.metric, this.range)
      : super(const AsyncValue.loading()) {
    _listenLive();
    refresh();
  }

  static const int maxPoints = 2000;

  final Ref _ref;
  final String deviceId;
  final String metric;
  final String range;

  bool get _supportsLiveAppend => range == '1h' || range == '24h';

  void _listenLive() {
    if (!_supportsLiveAppend) return;
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is TelemetryEvent && event.deviceId == deviceId) {
        final rawValue = event.data[metric];
        if (rawValue is num && !rawValue.toDouble().isNaN && !rawValue.toDouble().isInfinite) {
          appendPoint(SeriesPoint(time: event.timestamp, value: rawValue.toDouble()));
        }
      }
    });
  }

  Future<void> refresh() async {
    try {
      final points = await _ref.read(apiProvider).series(deviceId, metric, range: range);
      if (!mounted) return;
      state = AsyncValue.data(
        points.length > maxPoints ? points.sublist(points.length - maxPoints) : points,
      );
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  void appendPoint(SeriesPoint point) {
    if (!_supportsLiveAppend) return;
    final current = state.valueOrNull ?? const <SeriesPoint>[];
    final next = [...current, point];
    state = AsyncValue.data(
      next.length > maxPoints ? next.sublist(next.length - maxPoints) : next,
    );
  }
}

final npkSeriesProvider = StateNotifierProvider.autoDispose
    .family<NpkSeriesNotifier, AsyncValue<Map<String, List<SeriesPoint>>>, (String, String)>(
  (ref, args) => NpkSeriesNotifier(ref, args.$1, args.$2),
);

class NpkSeriesNotifier extends StateNotifier<AsyncValue<Map<String, List<SeriesPoint>>>> {
  NpkSeriesNotifier(this._ref, this.deviceId, this.range)
      : super(const AsyncValue.loading()) {
    _listenLive();
    refresh();
  }

  static const int maxPoints = 2000;

  final Ref _ref;
  final String deviceId;
  final String range;

  bool get _supportsLiveAppend => range == '1h' || range == '24h';

  void _listenLive() {
    if (!_supportsLiveAppend) return;
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is TelemetryEvent && event.deviceId == deviceId) {
        _appendFromTelemetry(event.data, event.timestamp);
      }
    });
  }

  Future<void> refresh() async {
    try {
      final api = _ref.read(apiProvider);
      final results = await Future.wait([
        api.series(deviceId, 'n', range: range),
        api.series(deviceId, 'p', range: range),
        api.series(deviceId, 'k', range: range),
      ]);
      if (!mounted) return;
      state = AsyncValue.data({
        'n': _cap(results[0]),
        'p': _cap(results[1]),
        'k': _cap(results[2]),
      });
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  void _appendFromTelemetry(Map<String, dynamic> data, DateTime timestamp) {
    final current = state.valueOrNull ?? const {'n': <SeriesPoint>[], 'p': <SeriesPoint>[], 'k': <SeriesPoint>[]};
    final updated = <String, List<SeriesPoint>>{
      for (final k in const ['n', 'p', 'k'])
        k: data[k] is num
            ? _cap([...(current[k] ?? const []), SeriesPoint(time: timestamp, value: (data[k] as num).toDouble())])
            : (current[k] ?? const []),
    };
    state = AsyncValue.data(updated);
  }

  List<SeriesPoint> _cap(List<SeriesPoint> list) =>
      list.length > maxPoints ? list.sublist(list.length - maxPoints) : list;
}

final robotStatusProvider = StateNotifierProvider.autoDispose
    .family<RobotStatusNotifier, AsyncValue<RobotStatus>, String>(
  (ref, deviceId) => RobotStatusNotifier(ref, deviceId),
);

class RobotStatusNotifier extends StateNotifier<AsyncValue<RobotStatus>> {
  RobotStatusNotifier(this._ref, this.deviceId) : super(const AsyncValue.loading()) {
    _listenLiveAndConnection();
    refresh();
  }

  final Ref _ref;
  final String deviceId;
  Timer? _fallbackTimer;

  void _listenLiveAndConnection() {
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is StatusEvent && event.deviceId == deviceId) {
        applyStatus(event.data, event.timestamp);
      }
    });

    final initialConn = _ref.read(connectionStateProvider).valueOrNull ??
        _ref.read(liveServiceProvider).currentState;
    _syncFallbackTimer(initialConn);

    _ref.listen<AsyncValue<LiveConnectionState>>(connectionStateProvider, (prev, next) {
      final conn = next.valueOrNull;
      if (conn != null) {
        _syncFallbackTimer(conn);
        if (conn == LiveConnectionState.connected &&
            prev?.valueOrNull != LiveConnectionState.connected) {
          refresh();
        }
      }
    });
  }

  void _syncFallbackTimer(LiveConnectionState conn) {
    if (conn == LiveConnectionState.connected) {
      _fallbackTimer?.cancel();
      _fallbackTimer = null;
    } else {
      _fallbackTimer ??= Timer.periodic(const Duration(seconds: 5), (_) {
        refresh();
      });
    }
  }

  Future<void> refresh() async {
    final cache = _ref.read(offlineCacheServiceProvider);
    try {
      final status = await _ref.read(apiProvider).robotStatus(deviceId);
      if (!mounted) return;
      state = AsyncValue.data(status);
      _ref.read(networkReachableProvider.notifier).state = true;
      final updatedAt = status.lastSeen ?? DateTime.now();
      _ref.read(deviceLastUpdatedProvider(deviceId).notifier).state = updatedAt;
      _ref.read(deviceFreshnessProvider(deviceId).notifier).state = DataFreshness.live;
      await cache.saveRobotStatus(deviceId, status, timestamp: updatedAt);
    } catch (e, st) {
      if (!mounted) return;
      _ref.read(networkReachableProvider.notifier).state = false;
      final cached = await cache.readRobotStatus(deviceId);
      if (!mounted) return;
      if (cached != null) {
        // Safety rule: cached robot status always sets online = false.
        state = AsyncValue.data(cached.status.copyWith(online: false));
        _ref.read(deviceLastUpdatedProvider(deviceId).notifier).state = cached.updatedAt;
        _ref.read(deviceFreshnessProvider(deviceId).notifier).state = DataFreshness.cached;
      } else {
        state = AsyncValue.error(e, st);
      }
    }
  }

  void applyStatus(Map<String, dynamic> data, DateTime timestamp) {
    final prev = state.valueOrNull;
    final next = RobotStatus.fromJson({
      'device_id': deviceId,
      'online': data['online'] ?? prev?.online ?? true,
      'last_seen': timestamp.toUtc().toIso8601String(),
      'mode': data['mode'] ?? prev?.mode.name,
      'battery': data['battery'] ?? prev?.battery,
      'lat': data['lat'] ?? prev?.lat,
      'lon': data['lon'] ?? prev?.lon,
      'current_task': data.containsKey('current_task') ? data['current_task'] : prev?.currentTask,
    });
    state = AsyncValue.data(next);
    _ref.read(networkReachableProvider.notifier).state = true;
    _ref.read(deviceLastUpdatedProvider(deviceId).notifier).state = timestamp;
    _ref.read(deviceFreshnessProvider(deviceId).notifier).state = DataFreshness.live;
    unawaited(
      _ref.read(offlineCacheServiceProvider).saveRobotStatus(
            deviceId,
            next,
            timestamp: timestamp,
          ),
    );
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    super.dispose();
  }
}

final commandHistoryProvider = StateNotifierProvider.autoDispose
    .family<CommandHistoryNotifier, AsyncValue<List<RobotCommand>>, String>(
  (ref, deviceId) => CommandHistoryNotifier(ref, deviceId),
);

class CommandHistoryNotifier extends StateNotifier<AsyncValue<List<RobotCommand>>> {
  CommandHistoryNotifier(this._ref, this.deviceId) : super(const AsyncValue.loading()) {
    _listenLive();
    refresh();
  }

  final Ref _ref;
  final String deviceId;

  void _listenLive() {
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is CommandUpdateEvent && event.deviceId == deviceId) {
        applyUpdate(event.cmdId, event.status);
      }
    });
  }

  Future<void> refresh() async {
    try {
      final list = await _ref.read(apiProvider).commandHistory(deviceId);
      if (mounted) state = AsyncValue.data(list);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  void applyUpdate(String cmdId, CommandStatus status) {
    final current = state.valueOrNull;
    if (current == null) {
      refresh();
      return;
    }
    var matched = false;
    final updated = [
      for (final cmd in current)
        if (cmd.cmdId == cmdId) ...[
          (() {
            matched = true;
            return cmd.copyWith(status: status);
          })(),
        ] else
          cmd,
    ];
    if (matched) {
      state = AsyncValue.data(updated);
    } else {
      refresh();
    }
  }
}

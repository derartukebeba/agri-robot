import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_client.dart';
import '../../core/live/live_event.dart';
import '../../core/live/live_service.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import 'models/control_lease.dart';
import 'models/robot_status.dart';

enum DriveSpeedPreset {
  slow(0.2, 'Slow'),
  normal(0.5, 'Normal'),
  fast(1.0, 'Fast');

  const DriveSpeedPreset(this.maxSpeed, this.label);

  final double maxSpeed;
  final String label;
}

abstract class DriveSocketPort {
  Stream<LiveEvent> get events;
  Stream<LiveConnectionState> get connectionStates;
  LiveConnectionState get currentState;
  bool sendJson(Map<String, dynamic> payload);
}

class LiveServiceDriveSocketAdapter implements DriveSocketPort {
  LiveServiceDriveSocketAdapter(this._service);

  final LiveService _service;

  @override
  Stream<LiveEvent> get events => _service.events;

  @override
  Stream<LiveConnectionState> get connectionStates => _service.connectionStates;

  @override
  LiveConnectionState get currentState => _service.currentState;

  @override
  bool sendJson(Map<String, dynamic> payload) => _service.sendJson(payload);
}

abstract class DriveLeaseApiPort {
  Future<ControlLease> acquireControlLease(String deviceId);
  Future<DateTime> heartbeatControlLease(String deviceId, String leaseId);
  Future<void> releaseControlLease(String deviceId, String leaseId);
}

class ApiDriveLeaseAdapter implements DriveLeaseApiPort {
  ApiDriveLeaseAdapter(this._api);

  final ApiClient _api;

  @override
  Future<ControlLease> acquireControlLease(String deviceId) =>
      _api.acquireControlLease(deviceId);

  @override
  Future<DateTime> heartbeatControlLease(String deviceId, String leaseId) =>
      _api.heartbeatControlLease(deviceId, leaseId);

  @override
  Future<void> releaseControlLease(String deviceId, String leaseId) =>
      _api.releaseControlLease(deviceId, leaseId);
}

class DriveState {
  const DriveState({
    this.leaseId,
    this.leaseExpiresAt,
    this.acquiredAt,
    this.acquiring = false,
    this.releasing = false,
    this.speedPreset = DriveSpeedPreset.slow,
    this.isPressed = false,
    this.vx = 0.0,
    this.wz = 0.0,
    this.lastSeq = 0,
    this.consecutiveHeartbeatFailures = 0,
    this.lastLatencyMs,
    this.lastAckAt,
    this.driveDisabledByLatency = false,
    this.connectionWarning,
    this.errorBanner,
    this.pausedMissionOnTakeover = false,
  });

  final String? leaseId;
  final DateTime? leaseExpiresAt;
  final DateTime? acquiredAt;
  final bool acquiring;
  final bool releasing;
  final DriveSpeedPreset speedPreset;
  final bool isPressed;
  final double vx;
  final double wz;
  final int lastSeq;
  final int consecutiveHeartbeatFailures;
  final int? lastLatencyMs;
  final DateTime? lastAckAt;
  final bool driveDisabledByLatency;
  final String? connectionWarning;
  final String? errorBanner;
  final bool pausedMissionOnTakeover;

  bool get hasLease => leaseId != null && leaseId!.isNotEmpty;

  DriveState copyWith({
    String? leaseId,
    bool clearLease = false,
    DateTime? leaseExpiresAt,
    DateTime? acquiredAt,
    bool? acquiring,
    bool? releasing,
    DriveSpeedPreset? speedPreset,
    bool? isPressed,
    double? vx,
    double? wz,
    int? lastSeq,
    int? consecutiveHeartbeatFailures,
    int? lastLatencyMs,
    bool clearLatency = false,
    DateTime? lastAckAt,
    bool? driveDisabledByLatency,
    String? connectionWarning,
    bool clearWarning = false,
    String? errorBanner,
    bool clearError = false,
    bool? pausedMissionOnTakeover,
  }) {
    return DriveState(
      leaseId: clearLease ? null : (leaseId ?? this.leaseId),
      leaseExpiresAt:
          clearLease ? null : (leaseExpiresAt ?? this.leaseExpiresAt),
      acquiredAt: clearLease ? null : (acquiredAt ?? this.acquiredAt),
      acquiring: acquiring ?? this.acquiring,
      releasing: releasing ?? this.releasing,
      speedPreset: speedPreset ?? this.speedPreset,
      isPressed: isPressed ?? this.isPressed,
      vx: vx ?? this.vx,
      wz: wz ?? this.wz,
      lastSeq: lastSeq ?? this.lastSeq,
      consecutiveHeartbeatFailures:
          consecutiveHeartbeatFailures ?? this.consecutiveHeartbeatFailures,
      lastLatencyMs: clearLatency ? null : (lastLatencyMs ?? this.lastLatencyMs),
      lastAckAt: clearLease ? null : (lastAckAt ?? this.lastAckAt),
      driveDisabledByLatency:
          driveDisabledByLatency ?? this.driveDisabledByLatency,
      connectionWarning:
          clearWarning ? null : (connectionWarning ?? this.connectionWarning),
      errorBanner: clearError ? null : (errorBanner ?? this.errorBanner),
      pausedMissionOnTakeover: clearLease
          ? false
          : (pausedMissionOnTakeover ?? this.pausedMissionOnTakeover),
    );
  }
}

final driveControllerProvider = StateNotifierProvider.autoDispose
    .family<DriveController, DriveState, String>((ref, deviceId) {
  final controller = DriveController(
    deviceId: deviceId,
    api: ApiDriveLeaseAdapter(ref.read(apiProvider)),
    socket: LiveServiceDriveSocketAdapter(ref.read(liveServiceProvider)),
  );
  ref.onDispose(controller.onScreenClosed);
  return controller;
});

class DriveController extends StateNotifier<DriveState> {
  DriveController({
    required this.deviceId,
    required DriveLeaseApiPort api,
    required DriveSocketPort socket,
    DateTime Function()? clock,
    this.drivePeriod = const Duration(milliseconds: 100), // 10 Hz
    this.heartbeatPeriod = const Duration(seconds: 2),
    this.maxLatencyMs = 500,
    this.ackTimeout = const Duration(seconds: 1),
  })  : _api = api,
        _socket = socket,
        _clock = clock ?? DateTime.now,
        super(const DriveState()) {
    _eventSub = _socket.events.listen(_handleLiveEvent);
    _connSub = _socket.connectionStates.listen((conn) {
      if (conn != LiveConnectionState.connected) {
        onConnectionLost();
      } else if (state.driveDisabledByLatency) {
        state = state.copyWith(
          driveDisabledByLatency: false,
          clearWarning: true,
        );
      }
    });
  }

  final String deviceId;
  final DriveLeaseApiPort _api;
  final DriveSocketPort _socket;
  final DateTime Function() _clock;
  final Duration drivePeriod;
  final Duration heartbeatPeriod;
  final int maxLatencyMs;
  final Duration ackTimeout;

  Timer? _driveTimer;
  Timer? _heartbeatTimer;
  Timer? _watchdogTimer;
  StreamSubscription<LiveEvent>? _eventSub;
  StreamSubscription<LiveConnectionState>? _connSub;

  final Map<int, DateTime> _pendingSeqTimes = {};
  DateTime? _unackedDriveSince;
  bool _heartbeatInFlight = false;
  bool _disposed = false;

  void setSpeedPreset(DriveSpeedPreset preset) {
    state = state.copyWith(speedPreset: preset);
  }

  /// Acquires lease, pauses if currently running in auto, switches mode to
  /// manual, and rolls back the lease if any step fails.
  Future<bool> takeManualControl({
    required RobotMode currentMode,
    required Future<void> Function() sendPause,
    required Future<void> Function() sendManualMode,
  }) async {
    if (state.acquiring) return false;
    state = state.copyWith(acquiring: true, clearError: true, clearWarning: true);

    ControlLease? lease;
    var pausedMission = false;
    try {
      lease = await _api.acquireControlLease(deviceId);
      if (_disposed) {
        await _safeReleaseRemote(lease.leaseId);
        return false;
      }

      state = state.copyWith(
        leaseId: lease.leaseId,
        leaseExpiresAt: lease.expiresAt,
        acquiredAt: _clock(),
        consecutiveHeartbeatFailures: 0,
        driveDisabledByLatency: false,
      );
      _startHeartbeat();

      if (currentMode == RobotMode.auto) {
        await sendPause();
        pausedMission = true;
      }
      await sendManualMode();

      if (_disposed) return false;
      state = state.copyWith(
        acquiring: false,
        pausedMissionOnTakeover: pausedMission,
      );
      return true;
    } catch (e) {
      if (lease != null) {
        await _stopTimersAndReleaseLocal(notifyRemote: true);
      }
      if (!_disposed) {
        state = state.copyWith(
          acquiring: false,
          clearLease: true,
          errorBanner: ApiException.friendlyMessage(e),
        );
      }
      return false;
    }
  }

  /// Releases the lease cleanly and returns whether an auto mission had been
  /// paused during takeover.
  Future<bool> giveBackControl() async {
    final wasPaused = state.pausedMissionOnTakeover;
    if (state.releasing) return wasPaused;
    state = state.copyWith(releasing: true);
    sendZeroStop();
    await _stopTimersAndReleaseLocal(notifyRemote: true);
    if (!_disposed) {
      state = state.copyWith(releasing: false);
    }
    return wasPaused;
  }

  /// Ensures a lease exists while the control screen is in manual mode.
  Future<void> ensureHeartbeatRunning() async {
    if (state.hasLease && _heartbeatTimer == null && !_disposed) {
      _startHeartbeat();
    }
  }

  /// Starts or updates the 10 Hz drive stream while the pad is touched.
  void startOrUpdateDrive(double rawVx, double rawWz) {
    if (!state.hasLease || state.driveDisabledByLatency) return;
    if (_socket.currentState != LiveConnectionState.connected) {
      onConnectionLost();
      return;
    }

    final limit = state.speedPreset.maxSpeed;
    final clampedVx = (rawVx.clamp(-1.0, 1.0)) * limit;
    final clampedWz = (rawWz.clamp(-1.0, 1.0)) * limit;

    state = state.copyWith(
      isPressed: true,
      vx: clampedVx,
      wz: clampedWz,
      clearError: true,
    );

    _unackedDriveSince ??= _clock();
    _sendCurrentDriveFrame();

    _driveTimer ??= Timer.periodic(drivePeriod, (_) {
      if (_disposed || !state.isPressed || !state.hasLease) return;
      _checkAckTimeout();
      if (state.driveDisabledByLatency || !state.isPressed) return;
      _sendCurrentDriveFrame();
    });

    _watchdogTimer ??= Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (_disposed || !state.isPressed) return;
      _checkAckTimeout();
    });
  }

  void releaseInput() {
    if (!state.isPressed && state.vx == 0 && state.wz == 0) return;
    _stopDrivingTimers();
    _unackedDriveSince = null;
    sendZeroStop();
  }

  void sendZeroStop() {
    final leaseId = state.leaseId;
    if (!_disposed) {
      state = state.copyWith(isPressed: false, vx: 0.0, wz: 0.0);
    }
    if (leaseId == null || leaseId.isEmpty) return;
    final nextSeq = state.lastSeq + 1;
    if (!_disposed) {
      state = state.copyWith(lastSeq: nextSeq);
    }
    _socket.sendJson({
      'type': 'drive',
      'lease_id': leaseId,
      'vx': 0.0,
      'wz': 0.0,
      'seq': nextSeq,
    });
  }

  void _sendCurrentDriveFrame() {
    final leaseId = state.leaseId;
    if (leaseId == null || leaseId.isEmpty) return;
    if (_socket.currentState != LiveConnectionState.connected) {
      onConnectionLost();
      return;
    }
    final nextSeq = state.lastSeq + 1;
    final sentAt = _clock();
    _pendingSeqTimes[nextSeq] = sentAt;
    if (_pendingSeqTimes.length > 100) {
      _pendingSeqTimes.remove(_pendingSeqTimes.keys.first);
    }
    state = state.copyWith(lastSeq: nextSeq);
    final ok = _socket.sendJson({
      'type': 'drive',
      'lease_id': leaseId,
      'vx': double.parse(state.vx.toStringAsFixed(3)),
      'wz': double.parse(state.wz.toStringAsFixed(3)),
      'seq': nextSeq,
    });
    if (!ok) {
      onConnectionLost();
    }
  }

  void _checkAckTimeout() {
    final waitingSince = _unackedDriveSince;
    if (waitingSince == null) return;
    final elapsed = _clock().difference(waitingSince);
    if (elapsed > ackTimeout && !state.driveDisabledByLatency) {
      _stopDrivingTimers();
      sendZeroStop();
      state = state.copyWith(
        driveDisabledByLatency: true,
        connectionWarning: 'No drive response for over 1 second. Pad disabled.',
      );
    }
  }

  void _handleLiveEvent(LiveEvent event) {
    if (_disposed) return;
    if (event is DriveAckEvent) {
      final sentAt = _pendingSeqTimes.remove(event.seq);
      final now = _clock();
      int? rttMs;
      if (sentAt != null) {
        rttMs = now.difference(sentAt).inMilliseconds;
        if (rttMs < 0) rttMs = 0;
      }
      _unackedDriveSince = state.isPressed ? now : null;
      final tooSlow = rttMs != null && rttMs > maxLatencyMs;
      if (tooSlow) {
        _stopDrivingTimers();
        sendZeroStop();
      }
      state = state.copyWith(
        lastLatencyMs: rttMs ?? state.lastLatencyMs,
        lastAckAt: now,
        driveDisabledByLatency: tooSlow,
        connectionWarning: tooSlow
            ? 'High latency (${rttMs}ms). Drive paused for safety.'
            : null,
        clearWarning: !tooSlow,
      );
    } else if (event is DriveRejectedEvent) {
      _stopDrivingTimers();
      sendZeroStop();
      if (event.reason == 'lease_expired') {
        _onLeaseLost('Control lost: lease expired');
      } else {
        state = state.copyWith(
          errorBanner: 'Drive rejected: ${event.reason}',
        );
      }
    }
  }

  void _startHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(heartbeatPeriod, (_) => _sendHeartbeat());
  }

  Future<void> _sendHeartbeat() async {
    final leaseId = state.leaseId;
    if (_disposed || leaseId == null || _heartbeatInFlight) return;
    _heartbeatInFlight = true;
    try {
      final expiresAt = await _api.heartbeatControlLease(deviceId, leaseId);
      if (_disposed || state.leaseId != leaseId) return;
      state = state.copyWith(
        leaseExpiresAt: expiresAt,
        consecutiveHeartbeatFailures: 0,
      );
    } catch (_) {
      if (_disposed || state.leaseId != leaseId) return;
      final failures = state.consecutiveHeartbeatFailures + 1;
      state = state.copyWith(consecutiveHeartbeatFailures: failures);
      if (failures >= 2) {
        await _onLeaseLost('Control lost');
      }
    } finally {
      _heartbeatInFlight = false;
    }
  }

  Future<void> _onLeaseLost(String message) async {
    _stopDrivingTimers();
    sendZeroStop();
    await _stopTimersAndReleaseLocal(notifyRemote: true);
    if (!_disposed) {
      state = state.copyWith(
        clearLease: true,
        errorBanner: message,
      );
    }
  }

  void onConnectionLost() {
    if (_disposed) return;
    final wasDriving = state.isPressed;
    _stopDrivingTimers();
    sendZeroStop();
    if (wasDriving || state.hasLease) {
      state = state.copyWith(
        driveDisabledByLatency: true,
        connectionWarning: 'Connection lost. Robot stopped.',
      );
    }
  }

  void onAppPaused() {
    if (_disposed) return;
    _stopDrivingTimers();
    sendZeroStop();
  }

  Future<void> onScreenClosed() async {
    if (_disposed) return;
    _disposed = true;
    _stopDrivingTimers();
    sendZeroStop();
    final leaseId = state.leaseId;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    await _eventSub?.cancel();
    await _connSub?.cancel();
    if (leaseId != null && leaseId.isNotEmpty) {
      await _safeReleaseRemote(leaseId);
    }
  }

  void _stopDrivingTimers() {
    _driveTimer?.cancel();
    _driveTimer = null;
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }

  Future<void> _stopTimersAndReleaseLocal({required bool notifyRemote}) async {
    _stopDrivingTimers();
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _unackedDriveSince = null;
    _pendingSeqTimes.clear();
    final leaseId = state.leaseId;
    if (!_disposed) {
      state = state.copyWith(clearLease: true, clearLatency: true);
    }
    if (notifyRemote && leaseId != null && leaseId.isNotEmpty) {
      await _safeReleaseRemote(leaseId);
    }
  }

  Future<void> _safeReleaseRemote(String leaseId) async {
    try {
      await _api.releaseControlLease(deviceId, leaseId);
    } catch (_) {}
  }

  @override
  void dispose() {
    if (!_disposed) {
      _disposed = true;
      _stopDrivingTimers();
      _heartbeatTimer?.cancel();
      _eventSub?.cancel();
      _connSub?.cancel();
    }
    super.dispose();
  }
}

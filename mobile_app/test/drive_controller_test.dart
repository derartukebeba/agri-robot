import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:agri_robot_app/core/live/live_event.dart';
import 'package:agri_robot_app/core/live/live_service.dart';
import 'package:agri_robot_app/features/robot/drive_controller.dart';
import 'package:agri_robot_app/features/robot/models/control_lease.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';

class _FakeDriveSocket implements DriveSocketPort {
  final eventsCtrl = StreamController<LiveEvent>.broadcast();
  final connCtrl = StreamController<LiveConnectionState>.broadcast();
  LiveConnectionState state = LiveConnectionState.connected;
  final List<Map<String, dynamic>> sent = [];

  @override
  Stream<LiveEvent> get events => eventsCtrl.stream;

  @override
  Stream<LiveConnectionState> get connectionStates => connCtrl.stream;

  @override
  LiveConnectionState get currentState => state;

  @override
  bool sendJson(Map<String, dynamic> payload) {
    if (state != LiveConnectionState.connected) return false;
    sent.add(payload);
    return true;
  }

  void emitDisconnect() {
    state = LiveConnectionState.reconnecting;
    connCtrl.add(state);
  }

  Future<void> close() async {
    await eventsCtrl.close();
    await connCtrl.close();
  }
}

class _FakeLeaseApi implements DriveLeaseApiPort {
  int acquireCalls = 0;
  int heartbeatCalls = 0;
  int releaseCalls = 0;
  bool failHeartbeats = false;

  @override
  Future<ControlLease> acquireControlLease(String deviceId) async {
    acquireCalls++;
    return ControlLease(
      leaseId: 'lease-1',
      expiresAt: DateTime.now().add(const Duration(seconds: 5)),
    );
  }

  @override
  Future<DateTime> heartbeatControlLease(
      String deviceId, String leaseId) async {
    heartbeatCalls++;
    if (failHeartbeats) throw Exception('network timeout');
    return DateTime.now().add(const Duration(seconds: 5));
  }

  @override
  Future<void> releaseControlLease(String deviceId, String leaseId) async {
    releaseCalls++;
  }
}

void main() {
  test('DriveController sends at 10 Hz only while pressed, respects speed limit, and stops on release/pause/disconnect', () async {
    var now = DateTime.utc(2026, 12, 16, 10, 0, 0);
    final socket = _FakeDriveSocket();
    final api = _FakeLeaseApi();
    final controller = DriveController(
      deviceId: 'rover-1',
      api: api,
      socket: socket,
      clock: () => now,
      drivePeriod: const Duration(milliseconds: 100),
      heartbeatPeriod: const Duration(seconds: 10),
    );
    addTearDown(() async {
      controller.dispose();
      await socket.close();
    });

    final ok = await controller.takeManualControl(
      currentMode: RobotMode.auto,
      sendPause: () async {},
      sendManualMode: () async {},
    );
    expect(ok, isTrue);
    expect(controller.state.hasLease, isTrue);
    expect(controller.state.pausedMissionOnTakeover, isTrue);
    expect(socket.sent, isEmpty); // Not sending drive frames while untouched

    // Hold forward at default Slow (0.2)
    controller.startOrUpdateDrive(1.0, 0.0);
    expect(socket.sent.length, 1);
    expect(socket.sent.last['vx'], 0.2);
    expect(socket.sent.last['wz'], 0.0);
    expect(socket.sent.last['lease_id'], 'lease-1');

    // Ack seq 1 quickly (20ms RTT) so watchdog stays happy
    now = now.add(const Duration(milliseconds: 20));
    socket.eventsCtrl.add(DriveAckEvent(seq: socket.sent.last['seq'] as int));

    // Wait ~260ms -> should emit 10Hz ticks (around 2 more frames)
    await Future<void>.delayed(const Duration(milliseconds: 260));
    final countWhileHeld = socket.sent.length;
    expect(countWhileHeld, greaterThanOrEqualTo(3));

    // Release finger -> immediately sends zero frame and stops 10Hz timer
    controller.releaseInput();
    expect(socket.sent.last['vx'], 0.0);
    expect(socket.sent.last['wz'], 0.0);
    final countAfterRelease = socket.sent.length;

    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(socket.sent.length, countAfterRelease); // zero ticks when released

    // Change speed preset to Normal (0.5) and pause app -> zero sent immediately
    controller.setSpeedPreset(DriveSpeedPreset.normal);
    controller.startOrUpdateDrive(-1.0, 0.5);
    expect(socket.sent.last['vx'], -0.5);
    expect(socket.sent.last['wz'], 0.25);

    controller.onAppPaused();
    expect(socket.sent.last['vx'], 0.0);
    expect(socket.sent.last['wz'], 0.0);

    // Hold again and disconnect WebSocket -> stops driving cleanly
    controller.startOrUpdateDrive(1.0, 0.0);
    socket.emitDisconnect();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(controller.state.isPressed, isFalse);
    expect(controller.state.driveDisabledByLatency, isTrue);
  });

  test('DriveController stops driving and releases locally after two missed heartbeats', () async {
    final socket = _FakeDriveSocket();
    final api = _FakeLeaseApi()..failHeartbeats = true;
    final controller = DriveController(
      deviceId: 'rover-1',
      api: api,
      socket: socket,
      heartbeatPeriod: const Duration(milliseconds: 40),
    );
    addTearDown(() async {
      controller.dispose();
      await socket.close();
    });

    await controller.takeManualControl(
      currentMode: RobotMode.idle,
      sendPause: () async {},
      sendManualMode: () async {},
    );
    expect(controller.state.hasLease, isTrue);

    await Future<void>.delayed(const Duration(milliseconds: 140));
    expect(api.heartbeatCalls, greaterThanOrEqualTo(2));
    expect(controller.state.hasLease, isFalse);
    expect(controller.state.errorBanner, 'Control lost');
    expect(api.releaseCalls, greaterThanOrEqualTo(1));
  });

  test('DriveController rolls back lease if switching to manual fails', () async {
    final socket = _FakeDriveSocket();
    final api = _FakeLeaseApi();
    final controller = DriveController(
      deviceId: 'rover-1',
      api: api,
      socket: socket,
      heartbeatPeriod: const Duration(seconds: 10),
    );
    addTearDown(() async {
      controller.dispose();
      await socket.close();
    });

    final ok = await controller.takeManualControl(
      currentMode: RobotMode.auto,
      sendPause: () async {},
      sendManualMode: () async => throw Exception('mode switch rejected'),
    );
    expect(ok, isFalse);
    expect(controller.state.hasLease, isFalse);
    expect(api.releaseCalls, 1);
  });
}

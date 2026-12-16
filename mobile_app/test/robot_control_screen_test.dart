import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agri_robot_app/core/api_client.dart';
import 'package:agri_robot_app/core/providers.dart';
import 'package:agri_robot_app/core/storage/token_storage.dart';
import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/features/dashboard/models/device.dart';
import 'package:agri_robot_app/features/map/models/field_model.dart';
import 'package:agri_robot_app/features/map/models/mission_model.dart';
import 'package:agri_robot_app/features/robot/models/control_lease.dart';
import 'package:agri_robot_app/features/robot/models/robot_capabilities.dart';
import 'package:agri_robot_app/features/robot/models/robot_command.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';
import 'package:agri_robot_app/features/robot/robot_control_screen.dart';
import 'package:agri_robot_app/features/robot/robot_controller.dart';
import 'package:agri_robot_app/features/robot/widgets/emergency_stop_button.dart';
import 'package:agri_robot_app/features/robot/widgets/manual_drive_pad.dart';

class _TestRobotApiClient extends ApiClient {
  _TestRobotApiClient({
    required this.status,
    this.capabilities = const RobotCapabilities(),
  }) : super(const TokenStorage());

  RobotStatus status;
  RobotCapabilities capabilities;

  @override
  Future<List<Device>> devices() async => [
        Device(
          id: 1,
          deviceId: 'rover-1',
          name: 'Field Rover',
          kind: 'rover',
          online: status.online,
        ),
      ];

  @override
  Future<RobotStatus> robotStatus(String deviceId) async => status;

  @override
  Future<RobotCapabilities> deviceCapabilities(String deviceId) async =>
      capabilities;

  @override
  Future<List<RobotCommand>> commandHistory(String deviceId) async => const [];

  @override
  Future<List<FieldModel>> fields() async => const [];

  @override
  Future<List<MissionModel>> missions() async => const [];

  @override
  Future<ControlLease> acquireControlLease(String deviceId) async =>
      ControlLease(
        leaseId: 'lease-1',
        expiresAt: DateTime.now().add(const Duration(seconds: 5)),
      );

  @override
  Future<DateTime> heartbeatControlLease(
          String deviceId, String leaseId) async =>
      DateTime.now().add(const Duration(seconds: 5));

  @override
  Future<void> releaseControlLease(String deviceId, String leaseId) async {}

  @override
  Future<RobotCommand> sendCommand(
    String id,
    String action, [
    Map<String, dynamic>? params,
  ]) async {
    if (action == 'set_mode' && params?['mode'] == 'manual') {
      status = RobotStatus(
        deviceId: id,
        online: true,
        lastSeen: DateTime.now(),
        mode: RobotMode.manual,
        battery: status.battery,
        manualDrive: status.manualDrive,
      );
    } else if (action == 'set_mode' && params?['mode'] == 'idle') {
      status = RobotStatus(
        deviceId: id,
        online: true,
        lastSeen: DateTime.now(),
        mode: RobotMode.idle,
        battery: status.battery,
        manualDrive: status.manualDrive,
      );
    }
    return RobotCommand(
      cmdId: 'cmd-$action',
      deviceId: id,
      action: action,
      status: CommandStatus.done,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<RobotCommand> commandStatus(String cmdId) async {
    return RobotCommand(
      cmdId: cmdId,
      deviceId: 'rover-1',
      action: cmdId.replaceFirst('cmd-', ''),
      status: CommandStatus.done,
      createdAt: DateTime.now(),
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('disables controls when robot is offline', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final offlineStatus = RobotStatus(
      deviceId: 'rover-1',
      online: false,
      lastSeen: DateTime.now().subtract(const Duration(minutes: 5)),
      mode: RobotMode.idle,
      battery: 64,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(_TestRobotApiClient(status: offlineStatus)),
        ],
        child: MaterialApp(
          theme: lightTheme,
          home: const RobotControlScreen(deviceId: 'rover-1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Robot is offline'), findsOneWidget);

    final startButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Start'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ).first,
    );
    final gotoButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Pick on map'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ).first,
    );
    final returnBaseButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Return to base'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ).first,
    );
    final modeSegment = tester.widget<SegmentedButton<RobotMode>>(
      find.byType(SegmentedButton<RobotMode>),
    );
    final emergencyButton = tester.widget<EmergencyStopButton>(
      find.byType(EmergencyStopButton),
    );

    expect(startButton.enabled, isFalse);
    expect(gotoButton.enabled, isFalse);
    expect(returnBaseButton.enabled, isFalse);
    expect(modeSegment.onSelectionChanged, isNull);
    expect(emergencyButton.enabled, isFalse);
  });

  testWidgets('manual drive pad is hidden unless manual_drive is true',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final manualWithoutFlag = RobotStatus(
      deviceId: 'rover-1',
      online: true,
      lastSeen: DateTime.now(),
      mode: RobotMode.manual,
      battery: 82,
      manualDrive: false,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(
            _TestRobotApiClient(
              status: manualWithoutFlag,
              capabilities: const RobotCapabilities(manualDrive: false),
            ),
          ),
        ],
        child: MaterialApp(
          theme: lightTheme,
          home: const RobotControlScreen(deviceId: 'rover-1'),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.byType(ManualDrivePad), findsNothing);
    expect(find.text('Give back control'), findsOneWidget);
  });

  testWidgets('Resume mission option shows after takeover from auto mode',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final autoStatus = RobotStatus(
      deviceId: 'rover-1',
      online: true,
      lastSeen: DateTime.now(),
      mode: RobotMode.auto,
      battery: 88,
      manualDrive: true,
    );
    final fakeApi = _TestRobotApiClient(
      status: autoStatus,
      capabilities: const RobotCapabilities(manualDrive: true),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(fakeApi),
          robotPollIntervalProvider
              .overrideWithValue(const Duration(milliseconds: 5)),
        ],
        child: MaterialApp(
          theme: lightTheme,
          home: const RobotControlScreen(deviceId: 'rover-1'),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Take manual control from auto
    await tester.tap(find.text('Take manual control'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take control'));
    await tester.pumpAndSettle();

    // Now in manual mode with lease held -> banner and ManualDrivePad appear
    expect(find.byType(ManualDrivePad), findsOneWidget);

    // Give back control -> must offer "Resume mission"
    await tester.tap(find.text('Give back control'));
    await tester.pumpAndSettle();
    expect(find.text('Resume mission'), findsOneWidget);
    expect(find.text('Stay idle'), findsOneWidget);

    await tester.tap(find.text('Stay idle'));
    await tester.pumpAndSettle();
  });

  testWidgets('emergency stop requires a 1 second long press', (tester) async {
    var triggered = 0;

    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: Center(
            child: EmergencyStopButton(
              enabled: true,
              sending: false,
              onTriggered: () => triggered++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(EmergencyStopButton));
    await tester.pump(const Duration(milliseconds: 200));
    expect(triggered, 0);

    final center = tester.getCenter(find.byType(EmergencyStopButton));
    final gesture = await tester.startGesture(center);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(triggered, 0);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    expect(triggered, 1);
    await gesture.up();
    await tester.pump();
  });
}

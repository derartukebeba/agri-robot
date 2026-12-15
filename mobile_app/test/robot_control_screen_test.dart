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
import 'package:agri_robot_app/features/robot/models/robot_command.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';
import 'package:agri_robot_app/features/robot/robot_control_screen.dart';
import 'package:agri_robot_app/features/robot/widgets/emergency_stop_button.dart';

class _OfflineFakeApiClient extends ApiClient {
  _OfflineFakeApiClient(this.status) : super(const TokenStorage());

  final RobotStatus status;

  @override
  Future<List<Device>> devices() async => const [
        Device(
          id: 1,
          deviceId: 'rover-1',
          name: 'Field Rover',
          kind: 'rover',
          online: false,
        ),
      ];

  @override
  Future<RobotStatus> robotStatus(String deviceId) async => status;

  @override
  Future<List<RobotCommand>> commandHistory(String deviceId) async => const [];

  @override
  Future<List<FieldModel>> fields() async => const [];

  @override
  Future<List<MissionModel>> missions() async => const [];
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
      mode: RobotMode.manual,
      battery: 64,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiProvider.overrideWithValue(_OfflineFakeApiClient(offlineStatus)),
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
    final stopButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Stop'),
        matching: find.bySubtype<ButtonStyleButton>(),
      ).first,
    );
    final gotoButton = tester.widget<ButtonStyleButton>(
      find.ancestor(
        of: find.text('Pick on map'),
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
    expect(stopButton.enabled, isFalse);
    expect(gotoButton.enabled, isFalse);
    expect(modeSegment.onSelectionChanged, isNull);
    expect(emergencyButton.enabled, isFalse);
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

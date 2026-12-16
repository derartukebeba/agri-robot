import 'package:flutter_test/flutter_test.dart';
import 'package:agri_robot_app/features/operations/models/operation_details.dart';
import 'package:agri_robot_app/features/operations/models/operation_log_model.dart';
import 'package:agri_robot_app/features/operations/utils/operations_csv_exporter.dart';
import 'package:agri_robot_app/features/robot/models/robot_control_policy.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';
import 'package:agri_robot_app/features/schedules/run_reasons.dart';

void main() {
  group('allowedControlsForMode', () {
    test('idle allows start, runMission, goTo, modeSelector, emergencyStop', () {
      final controls = allowedControlsForMode(RobotMode.idle);
      expect(
        controls,
        containsAll([
          RobotControlAction.start,
          RobotControlAction.runMission,
          RobotControlAction.goTo,
          RobotControlAction.modeSelector,
          RobotControlAction.emergencyStop,
        ]),
      );
      expect(controls.contains(RobotControlAction.manualDrivePad), isFalse);
    });

    test('auto allows pause, stop, returnToBase, takeManualControl, emergencyStop', () {
      final controls = allowedControlsForMode(RobotMode.auto);
      expect(
        controls,
        equals({
          RobotControlAction.pause,
          RobotControlAction.stop,
          RobotControlAction.returnToBase,
          RobotControlAction.takeManualControl,
          RobotControlAction.emergencyStop,
        }),
      );
    });

    test('paused allows resume, stop, returnToBase, takeManualControl, emergencyStop', () {
      final controls = allowedControlsForMode(RobotMode.paused);
      expect(
        controls,
        equals({
          RobotControlAction.resume,
          RobotControlAction.stop,
          RobotControlAction.returnToBase,
          RobotControlAction.takeManualControl,
          RobotControlAction.emergencyStop,
        }),
      );
    });

    test('manual hides manualDrivePad unless manualDriveEnabled is true', () {
      final withoutCap =
          allowedControlsForMode(RobotMode.manual, manualDriveEnabled: false);
      expect(withoutCap.contains(RobotControlAction.manualDrivePad), isFalse);
      expect(withoutCap.contains(RobotControlAction.giveBackControl), isTrue);

      final withCap =
          allowedControlsForMode(RobotMode.manual, manualDriveEnabled: true);
      expect(withCap.contains(RobotControlAction.manualDrivePad), isTrue);
    });

    test('returning allows stop and emergencyStop only; error allows clearError and emergencyStop', () {
      expect(
        allowedControlsForMode(RobotMode.returning),
        equals({RobotControlAction.stop, RobotControlAction.emergencyStop}),
      );
      expect(
        allowedControlsForMode(RobotMode.error),
        equals({RobotControlAction.clearError, RobotControlAction.emergencyStop}),
      );
    });
  });

  group('ScheduleRunReasons', () {
    test('maps all known reason codes and provides readable fallback', () {
      expect(ScheduleRunReasons.format('manual_control_active'),
          'Manual control active');
      expect(ScheduleRunReasons.format('robot_offline'), 'Robot offline');
      expect(ScheduleRunReasons.format('battery_low'), 'Battery below 30%');
      expect(ScheduleRunReasons.format('already_running'), 'Already running');
      expect(ScheduleRunReasons.format('server_down'), 'Server was down');
      expect(ScheduleRunReasons.format(null), '');
    });
  });

  group('OperationDetails & CSV export', () {
    test('parses typed seed, weed, spray, monitor details and handles missing fields', () {
      final seed = OperationLogModel.fromJson({
        'id': 1,
        'device_id': 'rover-1',
        'type': 'seed',
        'lat': 9.03,
        'lon': 38.74,
        'ts': '2026-12-16T07:00:00Z',
        'details': {'count': 120, 'spacing_cm': 25, 'depth_mm': 30},
      });
      expect(seed.typedDetails, isA<SeedDetails>());
      expect(seed.formattedSummary(), '120 seeds, 25 cm spacing, 30 mm depth');

      final weed = OperationLogModel.fromJson({
        'id': 2,
        'device_id': 'rover-1',
        'type': 'weed',
        'ts': '2026-12-16T07:05:00Z',
        'details': {
          'weeds_detected': 14,
          'weeds_removed': 12,
          'avg_confidence': 0.86,
        },
      });
      expect(weed.formattedSummary(), '14 detected, 12 removed (86% confidence)');

      final spray = OperationLogModel.fromJson({
        'id': 3,
        'device_id': 'rover-1',
        'type': 'spray',
        'ts': '2026-12-16T07:10:00Z',
        'details': {
          'liquid': 'fertilizer',
          'volume_ml': 250,
          'zone_id': 3,
          'trigger': 'ndvi',
        },
      });
      expect(
        spray.formattedSummary(),
        'Fertilizer 250 ml, zone 3, triggered by low NDVI',
      );

      final malformed = OperationLogModel.fromJson({
        'id': 4,
        'device_id': 'rover-1',
        'type': 'weird_future_type',
        'ts': 'bad-date',
        'details': null,
      });
      expect(malformed.typedDetails, isA<UnknownDetails>());

      final csv = OperationsCsvExporter.toCsv([seed, spray]);
      expect(csv, contains('time,robot,type,lat,lon,'));
      expect(csv, contains('rover-1,seed,9.030000,38.740000'));
      expect(csv, contains('fertilizer,250.0,3,ndvi'));
    });
  });
}

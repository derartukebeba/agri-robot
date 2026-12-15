import 'package:agri_robot_app/core/utils/addis_time_utils.dart';
import 'package:agri_robot_app/features/schedules/models/schedule_model.dart';
import 'package:agri_robot_app/features/schedules/utils/schedule_validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final nowUtc = DateTime.utc(2026, 12, 15, 6, 0); // 09:00 Addis time

  ScheduleModel existingDaily({
    int id = 1,
    String deviceId = 'robot-001',
    String name = 'Morning scan',
    String startTimeUtc = '03:30', // 06:30 Addis time
    bool enabled = true,
  }) {
    return ScheduleModel(
      id: id,
      deviceId: deviceId,
      missionId: 10,
      name: name,
      repeat: ScheduleRepeat.daily,
      startTimeUtc: startTimeUtc,
      weekdays: const [],
      startDateUtc: null,
      enabled: enabled,
    );
  }

  group('ScheduleValidator.validate', () {
    test('rejects one-time schedule in the past (Addis local time)', () {
      final draft = ScheduleDraft(
        name: 'Past run',
        deviceId: 'robot-001',
        missionId: 1,
        repeat: ScheduleRepeat.once,
        localHour: 8, // 08:00 Addis on 2026-12-15 -> 05:00 UTC < 06:00 UTC
        localMinute: 0,
        localDate: DateTime(2026, 12, 15),
      );

      final res = ScheduleValidator.validate(draft, const [], nowUtc: nowUtc);
      expect(res.isValid, isFalse);
      expect(res.error, contains('future'));
    });

    test('accepts one-time schedule in the future', () {
      final draft = ScheduleDraft(
        name: 'Future run',
        deviceId: 'robot-001',
        missionId: 1,
        repeat: ScheduleRepeat.once,
        localHour: 11, // 11:00 Addis -> 08:00 UTC > 06:00 UTC
        localMinute: 0,
        localDate: DateTime(2026, 12, 15),
      );

      final res = ScheduleValidator.validate(draft, const [], nowUtc: nowUtc);
      expect(res.isValid, isTrue);
      expect(res.error, isNull);
    });

    test('requires at least one weekday for weekly repeat', () {
      const draft = ScheduleDraft(
        name: 'Weekly run',
        deviceId: 'robot-001',
        missionId: 1,
        repeat: ScheduleRepeat.weekly,
        localHour: 7,
        localMinute: 0,
        localWeekdays: [],
      );

      final res = ScheduleValidator.validate(draft, const [], nowUtc: nowUtc);
      expect(res.isValid, isFalse);
      expect(res.error, contains('weekday'));
    });

    test('warns when another enabled schedule on same robot is within 2 hours',
        () {
      // Existing is 06:30 Addis. Draft is 07:45 Addis (75 min apart < 120 min).
      const draft = ScheduleDraft(
        name: 'Close scan',
        deviceId: 'robot-001',
        missionId: 2,
        repeat: ScheduleRepeat.weekly,
        localHour: 7,
        localMinute: 45,
        localWeekdays: [0, 2],
      );

      final res = ScheduleValidator.validate(
        draft,
        [existingDaily()],
        nowUtc: nowUtc,
      );
      expect(res.isValid, isTrue);
      expect(res.overlapWarning, isNotNull);
      expect(res.overlapWarning, contains('Morning scan'));
    });

    test('does not warn when >= 2 hours apart or on a different robot', () {
      const draftSameRobotFar = ScheduleDraft(
        name: 'Afternoon scan',
        deviceId: 'robot-001',
        missionId: 2,
        repeat: ScheduleRepeat.daily,
        localHour: 9,
        localMinute: 0, // 2h30m after 06:30
      );
      final resFar = ScheduleValidator.validate(
        draftSameRobotFar,
        [existingDaily()],
        nowUtc: nowUtc,
      );
      expect(resFar.overlapWarning, isNull);

      const draftOtherRobot = ScheduleDraft(
        name: 'Robot 2 morning',
        deviceId: 'robot-002',
        missionId: 2,
        repeat: ScheduleRepeat.daily,
        localHour: 6,
        localMinute: 45,
      );
      final resOther = ScheduleValidator.validate(
        draftOtherRobot,
        [existingDaily()],
        nowUtc: nowUtc,
      );
      expect(resOther.overlapWarning, isNull);
    });
  });

  group('AddisTimeUtils', () {
    test('converts UTC HH:mm to Africa/Addis_Ababa UTC+3 and back', () {
      expect(AddisTimeUtils.utcTimeStringToAddis('03:30'), '06:30');
      expect(AddisTimeUtils.addisTimeStringToUtc('06:30'), '03:30');
      expect(AddisTimeUtils.utcTimeStringToAddis('22:15'), '01:15');
      expect(AddisTimeUtils.addisTimeStringToUtc('01:15'), '22:15');
    });
  });
}

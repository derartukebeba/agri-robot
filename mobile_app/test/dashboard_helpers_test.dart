import 'package:flutter_test/flutter_test.dart';
import 'package:agri_robot_app/core/constants/thresholds.dart';
import 'package:agri_robot_app/features/dashboard/helpers/series_stats.dart';
import 'package:agri_robot_app/features/dashboard/models/series_point.dart';

void main() {
  group('SeriesStats.fromPoints', () {
    test('returns null for empty list', () {
      expect(SeriesStats.fromPoints(const []), isNull);
    });

    test('computes min, avg, and max accurately', () {
      final points = [
        SeriesPoint(time: DateTime.utc(2026, 12, 10, 10, 0), value: 20.0),
        SeriesPoint(time: DateTime.utc(2026, 12, 10, 10, 10), value: 45.0),
        SeriesPoint(time: DateTime.utc(2026, 12, 10, 10, 20), value: 25.0),
      ];

      final stats = SeriesStats.fromPoints(points)!;
      expect(stats.min, 20.0);
      expect(stats.avg, 30.0);
      expect(stats.max, 45.0);
    });
  });

  group('SensorThresholds.evaluateStatus', () {
    test('returns normal when value is null', () {
      expect(SensorThresholds.evaluateStatus('moisture', null), SensorStatus.normal);
      expect(SensorThresholds.evaluateStatus('ph', null), SensorStatus.normal);
    });

    test('evaluates moisture < 25 as critical', () {
      expect(SensorThresholds.evaluateStatus('moisture', 24.9), SensorStatus.critical);
      expect(SensorThresholds.evaluateStatus('moisture', 25.0), SensorStatus.normal);
    });

    test('evaluates pH outside 5.5 - 7.5 as warning', () {
      expect(SensorThresholds.evaluateStatus('ph', 5.4), SensorStatus.warning);
      expect(SensorThresholds.evaluateStatus('ph', 5.5), SensorStatus.normal);
      expect(SensorThresholds.evaluateStatus('ph', 7.5), SensorStatus.normal);
      expect(SensorThresholds.evaluateStatus('ph', 7.6), SensorStatus.warning);
    });

    test('evaluates temp > 35 as warning', () {
      expect(SensorThresholds.evaluateStatus('temp', 35.0), SensorStatus.normal);
      expect(SensorThresholds.evaluateStatus('temp', 35.1), SensorStatus.warning);
    });

    test('evaluates battery < 3.5 as critical', () {
      expect(SensorThresholds.evaluateStatus('battery', 3.4), SensorStatus.critical);
      expect(SensorThresholds.evaluateStatus('battery', 3.5), SensorStatus.normal);
    });
  });
}

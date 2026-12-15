import 'package:agri_robot_app/core/geo/geo_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // ~100m x 100m square near Addis Ababa (~1 hectare = 10,000 m²).
  // At lat 9.03 deg, 1 deg lat ~= 110,574m, 1 deg lon ~= 110,000m (cos(9.03)=0.9876).
  // Use 0.0009 deg (~100m) for simple sanity bounds.
  const rect = [
    GeoPoint(9.0300, 38.7400),
    GeoPoint(9.0300, 38.7409),
    GeoPoint(9.0309, 38.7409),
    GeoPoint(9.0309, 38.7400),
  ];

  group('GeoUtils.polygonAreaSquareMeters', () {
    test('returns realistic area for ~100m x 100m plot', () {
      final areaM2 = GeoUtils.polygonAreaSquareMeters(rect);
      final areaHa = GeoUtils.polygonAreaHectares(rect);

      expect(areaM2, greaterThan(9500));
      expect(areaM2, lessThan(10500));
      expect(areaHa, closeTo(areaM2 / 10000.0, 1e-6));
    });

    test('returns 0 when fewer than 3 vertices', () {
      expect(GeoUtils.polygonAreaSquareMeters(const []), 0);
      expect(
        GeoUtils.polygonAreaSquareMeters(const [
          GeoPoint(9.0, 38.7),
          GeoPoint(9.1, 38.8),
        ]),
        0,
      );
    });
  });

  group('GeoUtils.isPointInPolygon', () {
    test('detects interior and exterior points accurately', () {
      expect(
        GeoUtils.isPointInPolygon(const GeoPoint(9.03045, 38.74045), rect),
        isTrue,
      );
      expect(
        GeoUtils.isPointInPolygon(const GeoPoint(9.0320, 38.74045), rect),
        isFalse,
      );
      expect(
        GeoUtils.isPointInPolygon(const GeoPoint(9.03045, 38.7390), rect),
        isFalse,
      );
    });
  });

  group('GeoUtils.hasSelfIntersection', () {
    test('returns false for simple convex rectangle', () {
      expect(GeoUtils.hasSelfIntersection(rect), isFalse);
    });

    test('returns true for bowtie crossing polygon', () {
      const bowtie = [
        GeoPoint(9.0300, 38.7400),
        GeoPoint(9.0310, 38.7410),
        GeoPoint(9.0310, 38.7400),
        GeoPoint(9.0300, 38.7410),
      ];
      expect(GeoUtils.hasSelfIntersection(bowtie), isTrue);
    });
  });

  group('GeoUtils.generateRows', () {
    test('keeps all generated waypoints strictly inside polygon', () {
      final points = GeoUtils.generateRows(
        rect,
        spacingMeters: 15,
        angleDegrees: 0,
      );

      expect(points.length, greaterThanOrEqualTo(6));
      for (final p in points) {
        expect(
          GeoUtils.isPointInPolygon(p, rect),
          isTrue,
          reason: 'Waypoint $p fell outside polygon',
        );
      }
    });

    test('supports rotated scan angles and respects maxWaypoints cap', () {
      final points = GeoUtils.generateRows(
        rect,
        spacingMeters: 5,
        angleDegrees: 45,
        maxWaypoints: 10,
      );

      expect(points, isNotEmpty);
      expect(points.length, lessThanOrEqualTo(10));
      for (final p in points) {
        expect(GeoUtils.isPointInPolygon(p, rect), isTrue);
      }
    });
  });

  group('GeoUtils distance and duration', () {
    test('computes polyline distance and ETA at 0.5 m/s', () {
      const line = [
        GeoPoint(9.0300, 38.7400),
        GeoPoint(9.0309, 38.7400), // ~100 m north
      ];
      final dist = GeoUtils.polylineLengthMeters(line);
      final eta = GeoUtils.estimateDuration(line, speedMetersPerSecond: 0.5);

      expect(dist, greaterThan(95));
      expect(dist, lessThan(105));
      expect(eta.inSeconds, closeTo((dist / 0.5).round(), 1));
    });
  });
}

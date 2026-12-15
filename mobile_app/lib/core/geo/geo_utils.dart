import 'dart:math' as math;

/// A pure-Dart geographic coordinate in decimal degrees (WGS84).
class GeoPoint {
  const GeoPoint(this.lat, this.lon);

  final double lat;
  final double lon;

  factory GeoPoint.fromList(List<dynamic> pair) {
    return GeoPoint(
      (pair[0] as num).toDouble(),
      (pair[1] as num).toDouble(),
    );
  }

  List<double> toList() => <double>[lat, lon];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoPoint && lat == other.lat && lon == other.lon;

  @override
  int get hashCode => Object.hash(lat, lon);

  @override
  String toString() => 'GeoPoint($lat, $lon)';
}

/// Parameters for generating a back-and-forth (lawn-mower) path inside a polygon.
class RowGenerationParams {
  const RowGenerationParams({
    required this.boundary,
    required this.spacingMeters,
    required this.angleDegrees,
    this.maxWaypoints = 200,
  });

  final List<GeoPoint> boundary;
  final double spacingMeters;
  final double angleDegrees;
  final int maxWaypoints;
}

/// Pure-Dart agricultural field & path geometry utilities.
///
/// Designed so heavy operations like [generateRows] can run directly inside
/// Flutter's `compute()` isolate.
class GeoUtils {
  GeoUtils._();

  static const double _earthRadiusMeters = 6371000.0;
  static const double _degToRad = math.pi / 180.0;
  static const double _radToDeg = 180.0 / math.pi;

  /// Great-circle distance between two points in meters (Haversine formula).
  static double distanceMeters(GeoPoint a, GeoPoint b) {
    final dLat = (b.lat - a.lat) * _degToRad;
    final dLon = (b.lon - a.lon) * _degToRad;
    final lat1 = a.lat * _degToRad;
    final lat2 = b.lat * _degToRad;

    final sinDLat = math.sin(dLat / 2);
    final sinDLon = math.sin(dLon / 2);
    final h = sinDLat * sinDLat +
        math.cos(lat1) * math.cos(lat2) * sinDLon * sinDLon;
    final c = 2 * math.atan2(math.sqrt(h), math.sqrt(1 - h));
    return _earthRadiusMeters * c;
  }

  /// Total length in meters along an ordered list of waypoints.
  static double polylineLengthMeters(List<GeoPoint> points) {
    if (points.length < 2) return 0;
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += distanceMeters(points[i - 1], points[i]);
    }
    return total;
  }

  /// Estimated traversal time in seconds at [speedMetersPerSecond].
  static Duration estimateDuration(
    List<GeoPoint> points, {
    double speedMetersPerSecond = 0.5,
  }) {
    if (points.length < 2 || speedMetersPerSecond <= 0) {
      return Duration.zero;
    }
    final meters = polylineLengthMeters(points);
    return Duration(seconds: (meters / speedMetersPerSecond).round());
  }

  /// Geographic centroid of a list of points, or `null` if empty.
  static GeoPoint? centroid(List<GeoPoint> points) {
    if (points.isEmpty) return null;
    var sumLat = 0.0;
    var sumLon = 0.0;
    for (final p in points) {
      sumLat += p.lat;
      sumLon += p.lon;
    }
    return GeoPoint(sumLat / points.length, sumLon / points.length);
  }

  /// Projects [point] into local tangent-plane meters `(x=east, y=north)` relative
  /// to [origin].
  static ({double x, double y}) _toLocalMeters(GeoPoint point, GeoPoint origin) {
    final cosLat = math.cos(origin.lat * _degToRad);
    final x =
        (point.lon - origin.lon) * _degToRad * _earthRadiusMeters * cosLat;
    final y = (point.lat - origin.lat) * _degToRad * _earthRadiusMeters;
    return (x: x, y: y);
  }

  /// Inverse of [_toLocalMeters] back to WGS84 decimal degrees.
  static GeoPoint _fromLocalMeters(double x, double y, GeoPoint origin) {
    final cosLat = math.cos(origin.lat * _degToRad);
    final safeCos = cosLat.abs() < 1e-6 ? 1e-6 : cosLat;
    final lat = origin.lat + (y / _earthRadiusMeters) * _radToDeg;
    final lon = origin.lon + (x / (_earthRadiusMeters * safeCos)) * _radToDeg;
    return GeoPoint(lat, lon);
  }

  /// Computes polygon area in square meters using planar projection around the
  /// centroid and the shoelace formula. Returns 0 if fewer than 3 vertices.
  static double polygonAreaSquareMeters(List<GeoPoint> polygon) {
    if (polygon.length < 3) return 0;
    final origin = centroid(polygon)!;
    final projected = polygon.map((p) => _toLocalMeters(p, origin)).toList();

    var sum = 0.0;
    for (var i = 0; i < projected.length; i++) {
      final a = projected[i];
      final b = projected[(i + 1) % projected.length];
      sum += a.x * b.y - b.x * a.y;
    }
    return sum.abs() * 0.5;
  }

  /// Polygon area in hectares (`1 ha = 10,000 m²`).
  static double polygonAreaHectares(List<GeoPoint> polygon) =>
      polygonAreaSquareMeters(polygon) / 10000.0;

  /// Checks whether [point] lies inside [polygon] (ray-casting algorithm).
  /// Boundary vertices/edges are treated conservatively as inside when tolerance hits.
  static bool isPointInPolygon(GeoPoint point, List<GeoPoint> polygon) {
    if (polygon.length < 3) return false;
    var inside = false;
    for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final xi = polygon[i].lon;
      final yi = polygon[i].lat;
      final xj = polygon[j].lon;
      final yj = polygon[j].lat;

      final intersects = ((yi > point.lat) != (yj > point.lat)) &&
          (point.lon <
              (xj - xi) * (point.lat - yi) / ((yj - yi) == 0 ? 1e-12 : (yj - yi)) +
                  xi);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// Returns `true` if the closed polygon edges cross one another.
  /// Adjacent edges sharing a vertex are excluded unless collinearly overlapping.
  static bool hasSelfIntersection(List<GeoPoint> polygon) {
    final n = polygon.length;
    if (n < 4) return false;

    final origin = centroid(polygon)!;
    final pts = polygon.map((p) => _toLocalMeters(p, origin)).toList();

    for (var i = 0; i < n; i++) {
      final a1 = pts[i];
      final a2 = pts[(i + 1) % n];

      for (var j = i + 1; j < n; j++) {
        // Adjacent edges share a vertex.
        if (j == i || j == (i + 1) % n || (i == 0 && j == n - 1)) {
          continue;
        }
        final b1 = pts[j];
        final b2 = pts[(j + 1) % n];
        if (_segmentsIntersect(a1, a2, b1, b2)) {
          return true;
        }
      }
    }
    return false;
  }

  static bool _segmentsIntersect(
    ({double x, double y}) p1,
    ({double x, double y}) q1,
    ({double x, double y}) p2,
    ({double x, double y}) q2,
  ) {
    final o1 = _orientation(p1, q1, p2);
    final o2 = _orientation(p1, q1, q2);
    final o3 = _orientation(p2, q2, p1);
    final o4 = _orientation(p2, q2, q1);

    if (o1 != o2 && o3 != o4) return true;
    if (o1 == 0 && _onSegment(p1, p2, q1)) return true;
    if (o2 == 0 && _onSegment(p1, q2, q1)) return true;
    if (o3 == 0 && _onSegment(p2, p1, q2)) return true;
    if (o4 == 0 && _onSegment(p2, q1, q2)) return true;
    return false;
  }

  static int _orientation(
    ({double x, double y}) p,
    ({double x, double y}) q,
    ({double x, double y}) r,
  ) {
    const eps = 1e-9;
    final val = (q.y - p.y) * (r.x - q.x) - (q.x - p.x) * (r.y - q.y);
    if (val.abs() < eps) return 0;
    return val > 0 ? 1 : 2;
  }

  static bool _onSegment(
    ({double x, double y}) p,
    ({double x, double y}) q,
    ({double x, double y}) r,
  ) {
    return q.x <= math.max(p.x, r.x) + 1e-9 &&
        q.x >= math.min(p.x, r.x) - 1e-9 &&
        q.y <= math.max(p.y, r.y) + 1e-9 &&
        q.y >= math.min(p.y, r.y) - 1e-9;
  }

  /// Top-level isolate-safe function for `compute(generateRowsIsolate, params)`.
  static List<GeoPoint> generateRowsIsolate(RowGenerationParams params) {
    return generateRows(
      params.boundary,
      spacingMeters: params.spacingMeters,
      angleDegrees: params.angleDegrees,
      maxWaypoints: params.maxWaypoints,
    );
  }

  /// Generates a back-and-forth (lawn-mower) coverage path inside [boundary].
  ///
  /// [spacingMeters] is the perpendicular row distance (clamped >= 0.5 m).
  /// [angleDegrees] rotates the scan direction (0° = East-West rows).
  /// All returned waypoints stay inside (or on a slightly inset interior of)
  /// [boundary], capped at [maxWaypoints].
  static List<GeoPoint> generateRows(
    List<GeoPoint> boundary, {
    required double spacingMeters,
    double angleDegrees = 0,
    int maxWaypoints = 200,
  }) {
    if (boundary.length < 3 || spacingMeters <= 0 || maxWaypoints < 2) {
      return const [];
    }

    final safeSpacing = spacingMeters < 0.5 ? 0.5 : spacingMeters;
    final origin = centroid(boundary)!;
    final local = boundary.map((p) => _toLocalMeters(p, origin)).toList();

    // Rotate polygon by -angle so scanlines become horizontal y = const.
    final theta = -angleDegrees * _degToRad;
    final cosT = math.cos(theta);
    final sinT = math.sin(theta);

    ({double u, double v}) rotate(double x, double y) => (
          u: x * cosT - y * sinT,
          v: x * sinT + y * cosT,
        );

    ({double x, double y}) unrotate(double u, double v) => (
          x: u * cosT + v * sinT,
          y: -u * sinT + v * cosT,
        );

    final rot = local.map((p) => rotate(p.x, p.y)).toList();

    var minV = rot.first.v;
    var maxV = rot.first.v;
    for (final p in rot) {
      if (p.v < minV) minV = p.v;
      if (p.v > maxV) maxV = p.v;
    }

    final spanV = maxV - minV;
    if (spanV < 0.2) return const [];

    // Estimate minimum step so total vertices stay comfortably within maxWaypoints
    // (at least 2 points per row).
    var step = safeSpacing;
    final maxRows = math.max(1, maxWaypoints ~/ 2);
    if (spanV / step > maxRows) {
      step = spanV / maxRows;
    }

    final waypoints = <GeoPoint>[];
    var leftToRight = true;

    // Start half a step inside the bounding box so edge rows sit cleanly inside.
    for (var v = minV + step * 0.5; v <= maxV - step * 0.1; v += step) {
      final intersections = <double>[];
      for (var i = 0; i < rot.length; i++) {
        final a = rot[i];
        final b = rot[(i + 1) % rot.length];
        if ((a.v <= v && b.v > v) || (b.v <= v && a.v > v)) {
          final t = (v - a.v) / (b.v - a.v);
          intersections.add(a.u + t * (b.u - a.u));
        }
      }
      if (intersections.length < 2) continue;
      intersections.sort();

      // Pair intersections [0..1], [2..3], ... for concave polygons.
      final segments = <({double start, double end})>[];
      for (var k = 0; k + 1 < intersections.length; k += 2) {
        final s = intersections[k];
        final e = intersections[k + 1];
        if ((e - s) < 0.2) continue;
        // Inset slightly by 2% of segment length (max 0.25m) so points lie strictly
        // inside the polygon boundary.
        final inset = math.min(0.25, (e - s) * 0.05);
        segments.add((start: s + inset, end: e - inset));
      }

      if (segments.isEmpty) continue;
      final ordered = leftToRight ? segments : segments.reversed.toList();
      for (final seg in ordered) {
        final p1Rot = leftToRight ? seg.start : seg.end;
        final p2Rot = leftToRight ? seg.end : seg.start;

        for (final uVal in [p1Rot, p2Rot]) {
          if (waypoints.length >= maxWaypoints) break;
          final xy = unrotate(uVal, v);
          final geo = _fromLocalMeters(xy.x, xy.y, origin);
          if (isPointInPolygon(geo, boundary)) {
            waypoints.add(geo);
          }
        }
        if (waypoints.length >= maxWaypoints) break;
      }
      if (waypoints.length >= maxWaypoints) break;
      leftToRight = !leftToRight;
    }

    return waypoints;
  }

  /// Estimates the area in square kilometers of a lat/lon bounding box.
  static double boundingBoxAreaKm2({
    required double minLat,
    required double maxLat,
    required double minLon,
    required double maxLon,
  }) {
    final sw = GeoPoint(minLat, minLon);
    final nw = GeoPoint(maxLat, minLon);
    final se = GeoPoint(minLat, maxLon);
    final heightKm = distanceMeters(sw, nw) / 1000.0;
    final widthKm = distanceMeters(sw, se) / 1000.0;
    return heightKm * widthKm;
  }
}

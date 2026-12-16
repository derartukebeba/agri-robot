import math
from typing import Iterable, Sequence

EARTH_RADIUS_M = 6371000.0
MAX_WAYPOINTS = 200


def is_valid_coord(lat: object, lon: object) -> bool:
    if isinstance(lat, bool) or isinstance(lon, bool):
        return False
    if not isinstance(lat, (int, float)) or not isinstance(lon, (int, float)):
        return False
    if not (math.isfinite(lat) and math.isfinite(lon)):
        return False
    return -90.0 <= float(lat) <= 90.0 and -180.0 <= float(lon) <= 180.0


def normalize_points(points: Sequence[Sequence[float]]) -> list[list[float]]:
    if len(points) == 0:
        raise ValueError("Points list cannot be empty")
    out: list[list[float]] = []
    for pair in points:
        if not isinstance(pair, (list, tuple)) or len(pair) != 2:
            raise ValueError("Each point must be a [lat, lon] pair")
        lat, lon = pair[0], pair[1]
        if not is_valid_coord(lat, lon):
            raise ValueError("Coordinates must have lat in -90..90 and lon in -180..180")
        out.append([float(lat), float(lon)])
    return out


def _centroid(points: Sequence[Sequence[float]]) -> tuple[float, float]:
    n = len(points)
    return (
        sum(p[0] for p in points) / n,
        sum(p[1] for p in points) / n,
    )


def _to_local_meters(
    lat: float,
    lon: float,
    origin_lat: float,
    origin_lon: float,
) -> tuple[float, float]:
    cos_lat = math.cos(math.radians(origin_lat))
    x = math.radians(lon - origin_lon) * EARTH_RADIUS_M * cos_lat
    y = math.radians(lat - origin_lat) * EARTH_RADIUS_M
    return (x, y)


def _orientation(
    p: tuple[float, float],
    q: tuple[float, float],
    r: tuple[float, float],
) -> int:
    val = (q[1] - p[1]) * (r[0] - q[0]) - (q[0] - p[0]) * (r[1] - q[1])
    if abs(val) < 1e-9:
        return 0
    return 1 if val > 0 else 2


def _on_segment(
    p: tuple[float, float],
    q: tuple[float, float],
    r: tuple[float, float],
) -> bool:
    return (
        min(p[0], r[0]) - 1e-9 <= q[0] <= max(p[0], r[0]) + 1e-9
        and min(p[1], r[1]) - 1e-9 <= q[1] <= max(p[1], r[1]) + 1e-9
    )


def _segments_intersect(
    p1: tuple[float, float],
    q1: tuple[float, float],
    p2: tuple[float, float],
    q2: tuple[float, float],
) -> bool:
    o1 = _orientation(p1, q1, p2)
    o2 = _orientation(p1, q1, q2)
    o3 = _orientation(p2, q2, p1)
    o4 = _orientation(p2, q2, q1)
    if o1 != o2 and o3 != o4:
        return True
    if o1 == 0 and _on_segment(p1, p2, q1):
        return True
    if o2 == 0 and _on_segment(p1, q2, q1):
        return True
    if o3 == 0 and _on_segment(p2, p1, q2):
        return True
    if o4 == 0 and _on_segment(p2, q1, q2):
        return True
    return False


def has_self_intersection(boundary: Sequence[Sequence[float]]) -> bool:
    n = len(boundary)
    if n < 4:
        return False
    origin_lat, origin_lon = _centroid(boundary)
    pts = [_to_local_meters(p[0], p[1], origin_lat, origin_lon) for p in boundary]
    for i in range(n):
        a1 = pts[i]
        a2 = pts[(i + 1) % n]
        for j in range(i + 1, n):
            if j == i or j == (i + 1) % n or (i == 0 and j == n - 1):
                continue
            b1 = pts[j]
            b2 = pts[(j + 1) % n]
            if _segments_intersect(a1, a2, b1, b2):
                return True
    return False


def validate_boundary(raw_boundary: Sequence[Sequence[float]]) -> list[list[float]]:
    if len(raw_boundary) < 3:
        raise ValueError("Boundary must contain at least 3 points")
    pts = normalize_points(raw_boundary)
    if has_self_intersection(pts):
        raise ValueError("Boundary polygon edges cannot intersect")
    return pts


def polygon_area_m2(boundary: Sequence[Sequence[float]]) -> float:
    if len(boundary) < 3:
        return 0.0
    origin_lat, origin_lon = _centroid(boundary)
    pts = [_to_local_meters(p[0], p[1], origin_lat, origin_lon) for p in boundary]
    total = 0.0
    n = len(pts)
    for i in range(n):
        x1, y1 = pts[i]
        x2, y2 = pts[(i + 1) % n]
        total += x1 * y2 - x2 * y1
    return abs(total) * 0.5


def point_in_polygon(
    lat: float,
    lon: float,
    boundary: Sequence[Sequence[float]],
) -> bool:
    n = len(boundary)
    if n < 3:
        return False
    inside = False
    j = n - 1
    for i in range(n):
        yi, xi = boundary[i][0], boundary[i][1]
        yj, xj = boundary[j][0], boundary[j][1]
        intersects = ((yi > lat) != (yj > lat)) and (
            lon < (xj - xi) * (lat - yi) / ((yj - yi) or 1e-12) + xi
        )
        if intersects:
            inside = not inside
        j = i
    return inside


def validate_waypoints_in_field(
    raw_waypoints: Sequence[Sequence[float]],
    boundary: Sequence[Sequence[float]],
    max_waypoints: int = MAX_WAYPOINTS,
) -> list[list[float]]:
    if len(raw_waypoints) > max_waypoints:
        raise ValueError(f"Waypoints cannot exceed {max_waypoints} points")
    pts = normalize_points(raw_waypoints)
    for idx, (lat, lon) in enumerate(pts):
        if not point_in_polygon(lat, lon, boundary):
            raise ValueError(f"Waypoint #{idx + 1} is outside the field boundary")
    return pts

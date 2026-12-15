/// Shared constants for robot navigation, mission planning, and map defaults.
class RobotConstants {
  RobotConstants._();

  /// Assumed robot operating speed in meters per second for mission estimates.
  static const double defaultSpeedMetersPerSecond = 0.5;

  /// Maximum waypoints allowed in a single mission.
  static const int maxMissionWaypoints = 200;

  /// Default map center (Addis Ababa, Ethiopia).
  static const double defaultCenterLat = 9.03;
  static const double defaultCenterLon = 38.74;

  /// Distance threshold (meters) beyond which a Go-To target triggers a warning.
  static const double goToDistanceWarningMeters = 2000.0;

  /// Allowed zoom range when downloading offline map tiles.
  static const int offlineMinZoom = 13;
  static const int offlineMaxZoom = 17;

  /// Maximum bounding box span (km^2) permitted for a single offline tile download.
  static const double maxOfflineAreaKm2 = 25.0;

  /// Name of the FMTC offline tile store.
  static const String offlineTileStoreName = 'agri_robot_osm_tiles';
}

/// Maps schedule run skip/failure reason codes or backend messages into clear UI copy.
class ScheduleRunReasons {
  ScheduleRunReasons._();

  static const Map<String, String> _codeMap = {
    'manual_control_active': 'Manual control active',
    'manual': 'Manual control active',
    'robot_in_manual_mode': 'Manual control active',
    'robot_offline': 'Robot offline',
    'offline': 'Robot offline',
    'battery_low': 'Battery below 30%',
    'low_battery': 'Battery below 30%',
    'battery_below_30': 'Battery below 30%',
    'already_running': 'Already running',
    'busy': 'Already running',
    'robot_busy': 'Already running',
    'robot_already_running_a_task': 'Already running',
    'server_down': 'Server was down',
    'server_was_down': 'Server was down',
    'missed': 'Server was down',
  };

  static String format(String? rawReason) {
    if (rawReason == null || rawReason.trim().isEmpty) {
      return '';
    }
    final trimmed = rawReason.trim();
    final key = trimmed.toLowerCase().replaceAll(RegExp(r'[\s-]+'), '_');
    if (_codeMap.containsKey(key)) {
      return _codeMap[key]!;
    }
    if (key.contains('manual')) return 'Manual control active';
    if (key.contains('offline')) return 'Robot offline';
    if (key.contains('battery') || key.contains('30%')) {
      return 'Battery below 30%';
    }
    if (key.contains('running') || key.contains('busy')) {
      return 'Already running';
    }
    if (key.contains('server')) return 'Server was down';
    return trimmed;
  }
}

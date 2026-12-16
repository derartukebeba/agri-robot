enum CommandAction {
  start('start', 'Start'),
  stop('stop', 'Stop'),
  pause('pause', 'Pause'),
  resume('resume', 'Resume'),
  returnToBase('return_to_base', 'Return to base'),
  emergencyStop('emergency_stop', 'Emergency stop'),
  goto('goto', 'Go to location'),
  setMode('set_mode', 'Mode change'),
  runMission('run_mission', 'Run mission'),
  move('move', 'Move'),
  unknown('unknown', 'Command');

  const CommandAction(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static CommandAction fromString(String? value) {
    final normalized = value?.toLowerCase();
    for (final action in values) {
      if (action.apiValue == normalized) return action;
    }
    return CommandAction.unknown;
  }
}

enum CommandStatus {
  sent,
  accepted,
  done,
  failed,
  timeout,
  unknown;

  static CommandStatus fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'sent':
        return CommandStatus.sent;
      case 'accepted':
        return CommandStatus.accepted;
      case 'done':
        return CommandStatus.done;
      case 'failed':
        return CommandStatus.failed;
      case 'timeout':
        return CommandStatus.timeout;
      default:
        return CommandStatus.unknown;
    }
  }

  String get label {
    switch (this) {
      case CommandStatus.sent:
        return 'Sent';
      case CommandStatus.accepted:
        return 'Accepted';
      case CommandStatus.done:
        return 'Done';
      case CommandStatus.failed:
        return 'Failed';
      case CommandStatus.timeout:
        return 'Timeout';
      case CommandStatus.unknown:
        return 'Unknown';
    }
  }

  bool get isCompleted =>
      this == CommandStatus.accepted ||
      this == CommandStatus.done ||
      this == CommandStatus.failed ||
      this == CommandStatus.timeout;
}

class RobotCommand {
  const RobotCommand({
    required this.cmdId,
    this.deviceId,
    required this.action,
    required this.status,
    required this.createdAt,
  });

  final String cmdId;
  final String? deviceId;
  final String action;
  final CommandStatus status;
  final DateTime createdAt;

  CommandAction get actionEnum => CommandAction.fromString(action);

  RobotCommand copyWith({CommandStatus? status}) {
    return RobotCommand(
      cmdId: cmdId,
      deviceId: deviceId,
      action: action,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  factory RobotCommand.fromJson(Map<String, dynamic> json) {
    return RobotCommand(
      cmdId: json['cmd_id'] as String,
      deviceId: json['device_id'] as String?,
      action: json['action'] as String,
      status: CommandStatus.fromString(json['status'] as String?),
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

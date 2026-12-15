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

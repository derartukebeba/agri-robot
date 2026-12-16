import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/geo/geo_utils.dart';
import '../../core/live/live_event.dart';
import '../../core/live/live_service.dart';
import '../../core/providers.dart';
import 'models/robot_command.dart';
import 'models/robot_status.dart';

final robotPollIntervalProvider = Provider<Duration>((_) => const Duration(seconds: 1));
final robotMaxPollAttemptsProvider = Provider<int>((_) => 15);

class CommandOutcome {
  const CommandOutcome({
    required this.cmdId,
    required this.action,
    required this.status,
    required this.message,
  });

  final String cmdId;
  final String action;
  final CommandStatus status;
  final String message;
}

class RobotControlState {
  const RobotControlState({
    this.activeAction,
    this.emergencySending = false,
    this.timedOutCmdIds = const {},
  });

  final String? activeAction;
  final bool emergencySending;
  final Set<String> timedOutCmdIds;

  bool get isBusy => activeAction != null;

  RobotControlState copyWith({
    String? activeAction,
    bool clearActiveAction = false,
    bool? emergencySending,
    Set<String>? timedOutCmdIds,
  }) {
    return RobotControlState(
      activeAction: clearActiveAction ? null : (activeAction ?? this.activeAction),
      emergencySending: emergencySending ?? this.emergencySending,
      timedOutCmdIds: timedOutCmdIds ?? this.timedOutCmdIds,
    );
  }
}

final robotControllerProvider =
    NotifierProvider.autoDispose.family<RobotController, RobotControlState, String>(
  RobotController.new,
);

class RobotController extends AutoDisposeFamilyNotifier<RobotControlState, String> {
  bool _disposed = false;

  @override
  RobotControlState build(String arg) {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return const RobotControlState();
  }

  Future<CommandOutcome?> start() => _executeCommand('start');

  Future<CommandOutcome?> stop() => _executeCommand('stop');

  Future<CommandOutcome?> pause() => _executeCommand('pause');

  Future<CommandOutcome?> resume() => _executeCommand('resume');

  Future<CommandOutcome?> returnToBase() => _executeCommand('return_to_base');

  Future<CommandOutcome?> clearError() =>
      _executeCommand('set_mode', params: {'mode': 'idle'});

  Future<CommandOutcome?> emergencyStop() =>
      _executeCommand('emergency_stop', isEmergency: true);

  Future<CommandOutcome?> setMode(RobotMode mode) =>
      _executeCommand('set_mode', params: {'mode': mode.name});

  Future<CommandOutcome?> goTo(double lat, double lon) =>
      _executeCommand('goto', params: {'lat': lat, 'lon': lon});

  Future<CommandOutcome?> runMission({
    required int missionId,
    required List<GeoPoint> waypoints,
  }) =>
      _executeCommand(
        'run_mission',
        params: {
          'mission_id': missionId,
          'waypoints': waypoints.map((w) => w.toList()).toList(),
        },
      );

  Future<CommandOutcome?> _executeCommand(
    String action, {
    Map<String, dynamic>? params,
    bool isEmergency = false,
  }) async {
    if (isEmergency && state.emergencySending) return null;
    if (!isEmergency && state.isBusy) return null;

    state = isEmergency
        ? state.copyWith(emergencySending: true)
        : state.copyWith(activeAction: action);

    final api = ref.read(apiProvider);
    final liveService = ref.read(liveServiceProvider);
    final pollInterval = ref.read(robotPollIntervalProvider);
    final maxAttempts = ref.read(robotMaxPollAttemptsProvider);

    try {
      final sent = await api.sendCommand(arg, action, params);
      if (!_disposed) {
        ref.invalidate(commandHistoryProvider(arg));
      }

      if (sent.status == CommandStatus.accepted ||
          sent.status == CommandStatus.done ||
          sent.status == CommandStatus.failed) {
        if (!_disposed) {
          ref.invalidate(robotStatusProvider(arg));
        }
        return CommandOutcome(
          cmdId: sent.cmdId,
          action: action,
          status: sent.status,
          message: _outcomeMessage(action, sent.status),
        );
      }

      final ackStatus = liveService.currentState == LiveConnectionState.connected
          ? await _waitForLiveAck(liveService, sent.cmdId, pollInterval * maxAttempts)
          : await _pollForAck(api, sent.cmdId, pollInterval, maxAttempts);

      if (_disposed) return null;

      if (ackStatus != null) {
        ref.invalidate(commandHistoryProvider(arg));
        ref.invalidate(robotStatusProvider(arg));
        return CommandOutcome(
          cmdId: sent.cmdId,
          action: action,
          status: ackStatus,
          message: _outcomeMessage(action, ackStatus),
        );
      }

      state = state.copyWith(
        timedOutCmdIds: {...state.timedOutCmdIds, sent.cmdId},
      );
      ref.invalidate(commandHistoryProvider(arg));

      return CommandOutcome(
        cmdId: sent.cmdId,
        action: action,
        status: CommandStatus.timeout,
        message: 'Robot did not respond',
      );
    } finally {
      if (!_disposed) {
        state = isEmergency
            ? state.copyWith(emergencySending: false)
            : state.copyWith(clearActiveAction: true);
      }
    }
  }

  Future<CommandStatus?> _waitForLiveAck(
    LiveService liveService,
    String cmdId,
    Duration timeout,
  ) async {
    final completer = Completer<CommandStatus?>();
    late final StreamSubscription<LiveEvent> sub;
    final timer = Timer(timeout, () {
      if (!completer.isCompleted) completer.complete(null);
    });

    sub = liveService.events.listen((event) {
      if (event is CommandUpdateEvent && event.cmdId == cmdId) {
        if (event.status == CommandStatus.accepted ||
            event.status == CommandStatus.done ||
            event.status == CommandStatus.failed) {
          if (!completer.isCompleted) completer.complete(event.status);
        }
      }
    });

    try {
      return await completer.future;
    } finally {
      timer.cancel();
      await sub.cancel();
    }
  }

  Future<CommandStatus?> _pollForAck(
    dynamic api,
    String cmdId,
    Duration pollInterval,
    int maxAttempts,
  ) async {
    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      await Future<void>.delayed(pollInterval);
      if (_disposed) return null;

      final latest = await api.commandStatus(cmdId);
      if (_disposed) return null;

      if (latest.status == CommandStatus.accepted ||
          latest.status == CommandStatus.done ||
          latest.status == CommandStatus.failed) {
        return latest.status;
      }
    }
    return null;
  }

  String _outcomeMessage(String action, CommandStatus status) {
    final label = _actionLabel(action);
    switch (status) {
      case CommandStatus.accepted:
        return '$label command accepted';
      case CommandStatus.done:
        return '$label command completed';
      case CommandStatus.failed:
        return '$label command failed';
      case CommandStatus.timeout:
        return 'Robot did not respond';
      case CommandStatus.sent:
      case CommandStatus.unknown:
        return '$label command sent';
    }
  }

  String _actionLabel(String action) {
    switch (action) {
      case 'start':
        return 'Start';
      case 'stop':
        return 'Stop';
      case 'pause':
        return 'Pause';
      case 'resume':
        return 'Resume';
      case 'return_to_base':
        return 'Return to base';
      case 'run_mission':
        return 'Run mission';
      case 'emergency_stop':
        return 'Emergency stop';
      case 'set_mode':
        return 'Mode change';
      case 'goto':
        return 'Go to location';
      default:
        return action;
    }
  }
}

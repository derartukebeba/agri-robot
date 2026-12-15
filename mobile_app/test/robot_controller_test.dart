import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:agri_robot_app/core/api_client.dart';
import 'package:agri_robot_app/core/providers.dart';
import 'package:agri_robot_app/core/storage/token_storage.dart';
import 'package:agri_robot_app/features/robot/models/robot_command.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';
import 'package:agri_robot_app/features/robot/robot_controller.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient({
    required this.pollStatuses,
  }) : super(const TokenStorage());

  final List<CommandStatus> pollStatuses;
  int _pollIndex = 0;

  @override
  Future<RobotStatus> robotStatus(String deviceId) async {
    return RobotStatus(
      deviceId: deviceId,
      online: true,
      lastSeen: DateTime.now(),
      mode: RobotMode.idle,
      battery: 85,
    );
  }

  @override
  Future<List<RobotCommand>> commandHistory(String deviceId) async => const [];

  @override
  Future<RobotCommand> sendCommand(
    String id,
    String action, [
    Map<String, dynamic>? params,
  ]) async {
    return RobotCommand(
      cmdId: 'cmd-123',
      deviceId: id,
      action: action,
      status: CommandStatus.sent,
      createdAt: DateTime.now(),
    );
  }

  @override
  Future<RobotCommand> commandStatus(String cmdId) async {
    final next = _pollIndex < pollStatuses.length
        ? pollStatuses[_pollIndex++]
        : pollStatuses.last;
    return RobotCommand(
      cmdId: cmdId,
      deviceId: 'rover-1',
      action: 'start',
      status: next,
      createdAt: DateTime.now(),
    );
  }
}

void main() {
  ProviderContainer makeContainer(_FakeApiClient fakeApi) {
    final container = ProviderContainer(
      overrides: [
        apiProvider.overrideWithValue(fakeApi),
        robotPollIntervalProvider.overrideWithValue(Duration.zero),
        robotMaxPollAttemptsProvider.overrideWithValue(3),
      ],
    );
    final sub = container.listen(robotControllerProvider('rover-1'), (_, __) {});
    addTearDown(() {
      sub.close();
      container.dispose();
    });
    return container;
  }

  group('RobotController polling', () {
    test('returns done when command transitions from sent to done', () async {
      final fakeApi = _FakeApiClient(
        pollStatuses: [CommandStatus.sent, CommandStatus.done],
      );
      final container = makeContainer(fakeApi);

      final outcome = await container.read(robotControllerProvider('rover-1').notifier).start();

      expect(outcome, isNotNull);
      expect(outcome!.status, CommandStatus.done);
      expect(outcome.message, 'Start command completed');
      expect(container.read(robotControllerProvider('rover-1')).isBusy, isFalse);
    });

    test('returns failed when command fails during polling', () async {
      final fakeApi = _FakeApiClient(
        pollStatuses: [CommandStatus.failed],
      );
      final container = makeContainer(fakeApi);

      final outcome = await container.read(robotControllerProvider('rover-1').notifier).stop();

      expect(outcome, isNotNull);
      expect(outcome!.status, CommandStatus.failed);
      expect(outcome.message, 'Stop command failed');
    });

    test('marks command as timeout when no acknowledgement arrives', () async {
      final fakeApi = _FakeApiClient(
        pollStatuses: [CommandStatus.sent, CommandStatus.sent, CommandStatus.sent],
      );
      final container = makeContainer(fakeApi);

      final outcome = await container
          .read(robotControllerProvider('rover-1').notifier)
          .goTo(9.03, 38.74);

      expect(outcome, isNotNull);
      expect(outcome!.status, CommandStatus.timeout);
      expect(outcome.message, 'Robot did not respond');
      expect(
        container.read(robotControllerProvider('rover-1')).timedOutCmdIds,
        contains('cmd-123'),
      );
    });
  });

  group('RobotStatus staleness & enum fallbacks', () {
    test('treats status older than 60s as offline', () {
      final stale = RobotStatus(
        deviceId: 'rover-1',
        online: true,
        lastSeen: DateTime.now().subtract(const Duration(seconds: 65)),
        mode: RobotMode.idle,
        battery: 90,
      );
      expect(stale.isEffectiveOnline(), isFalse);
      expect(RobotMode.fromString('weird'), RobotMode.unknown);
      expect(CommandStatus.fromString('weird'), CommandStatus.unknown);
    });
  });
}

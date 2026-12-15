import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:agri_robot_app/core/api_client.dart';
import 'package:agri_robot_app/core/config.dart';
import 'package:agri_robot_app/core/live/live_event.dart';
import 'package:agri_robot_app/core/live/live_service.dart';
import 'package:agri_robot_app/core/providers.dart';
import 'package:agri_robot_app/core/storage/token_storage.dart';
import 'package:agri_robot_app/features/alerts/models/alert_item.dart';
import 'package:agri_robot_app/features/dashboard/models/sensor_reading.dart';
import 'package:agri_robot_app/features/robot/models/robot_command.dart';

class _MemoryTokenStorage extends TokenStorage {
  _MemoryTokenStorage(this.token);
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;

  @override
  Future<void> deleteToken() async => token = null;
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(super.storage);

  @override
  Future<SensorReading> latest(String id) async {
    return const SensorReading(moisture: 30.0, ph: 6.5);
  }

  @override
  Future<List<AlertItem>> alerts() async => const [];
}

class _FakeWebSocketSink implements WebSocketSink {
  _FakeWebSocketSink(this.channel);

  final _FakeWebSocketChannel channel;
  final List<dynamic> sentMessages = [];

  @override
  void add(dynamic data) {
    sentMessages.add(data);
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  Future<dynamic> addStream(Stream<dynamic> stream) async {
    await for (final item in stream) {
      sentMessages.add(item);
    }
  }

  @override
  Future<dynamic> close([int? closeCode, String? closeReason]) async {
    channel._closeCode = closeCode ?? channel._closeCode;
    channel._closeReason = closeReason ?? channel._closeReason;
    await channel._incoming.close();
  }

  @override
  Future<dynamic> get done => channel._incoming.done;
}

class _FakeWebSocketChannel implements WebSocketChannel {
  final _incoming = StreamController<dynamic>.broadcast();
  late final _FakeWebSocketSink _sink = _FakeWebSocketSink(this);

  int? _closeCode;
  String? _closeReason;

  @override
  int? get closeCode => _closeCode;

  @override
  String? get closeReason => _closeReason;

  @override
  String? get protocol => null;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  WebSocketSink get sink => _sink;

  @override
  Stream<dynamic> get stream => _incoming.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  void pushServerMessage(dynamic message) {
    if (!_incoming.isClosed) _incoming.add(message);
  }

  Future<void> closeFromServer([int? code]) async {
    _closeCode = code;
    await _incoming.close();
  }
}

void main() {
  group('LiveEvent.tryParse', () {
    test('parses telemetry, status, alert, and command_update events', () {
      final telemetry = LiveEvent.tryParse(jsonEncode({
        'type': 'telemetry',
        'device_id': 'node-001',
        'data': {'moisture': 41.2, 'ph': 6.4},
        'ts': 1733800000,
      }));
      expect(telemetry, isA<TelemetryEvent>());
      final t = telemetry! as TelemetryEvent;
      expect(t.deviceId, 'node-001');
      expect(t.data['moisture'], 41.2);

      final status = LiveEvent.tryParse(jsonEncode({
        'type': 'status',
        'device_id': 'robot-001',
        'data': {'online': true, 'mode': 'auto', 'battery': 78},
        'ts': 1733800010,
      }));
      expect(status, isA<StatusEvent>());
      expect((status! as StatusEvent).data['mode'], 'auto');

      final alert = LiveEvent.tryParse(jsonEncode({
        'type': 'alert',
        'data': {
          'id': 12,
          'device_id': 'node-001',
          'message': 'Low moisture',
          'value': 18.0,
          'created_at': '2026-12-11T10:00:00Z',
        },
      }));
      expect(alert, isA<AlertEvent>());
      final alertEvent = alert! as AlertEvent;
      expect(alertEvent.alert.id, 12);
      expect(alertEvent.alert.acknowledged, isFalse);

      final cmd = LiveEvent.tryParse(jsonEncode({
        'type': 'command_update',
        'data': {
          'cmd_id': 'cmd-1',
          'device_id': 'robot-001',
          'status': 'done',
        },
      }));
      expect(cmd, isA<CommandUpdateEvent>());
      expect((cmd! as CommandUpdateEvent).status, CommandStatus.done);
    });

    test('ignores unknown types, ping, and malformed JSON safely', () {
      expect(LiveEvent.isPing('{"type":"ping"}'), isTrue);
      expect(LiveEvent.tryParse('{"type":"ping"}'), isNull);
      expect(LiveEvent.tryParse('{"type":"future_event","data":{}}'), isNull);
      expect(LiveEvent.tryParse('{not valid json'), isNull);
      expect(LiveEvent.tryParse('{"type":"telemetry","device_id":123}'), isNull);
      expect(LiveEvent.tryParse(null), isNull);
    });
  });

  group('ReconnectBackoff', () {
    test('follows exponential sequence capped at 30s and resets cleanly', () {
      final backoff = ReconnectBackoff(maxSeconds: 30);

      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 1));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 2));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 4));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 8));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 16));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 30));
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 30));

      backoff.reset();
      expect(backoff.attempt, 0);
      expect(backoff.nextDelay(withJitter: false), const Duration(seconds: 1));
    });
  });

  group('LiveService & providers integration', () {
    test('replies to ping with pong, handles 4401 without reconnect, updates latestProvider, and deduplicates alerts', () async {
      final storage = _MemoryTokenStorage('jwt-token-xyz');
      late _FakeWebSocketChannel fakeChannel;
      Uri? connectedUri;
      var unauthorizedCount = 0;

      final liveService = LiveService(
        tokenStorage: storage,
        wsBaseUrl: 'https://agri.example.com/ws/live',
        throttleInterval: Duration.zero,
        channelFactory: (uri) {
          connectedUri = uri;
          fakeChannel = _FakeWebSocketChannel();
          return fakeChannel;
        },
        onUnauthorized: () => unauthorizedCount++,
      );

      final container = ProviderContainer(
        overrides: [
          tokenStorageProvider.overrideWithValue(storage),
          apiProvider.overrideWithValue(_FakeApiClient(storage)),
          liveServiceProvider.overrideWithValue(liveService),
        ],
      );
      addTearDown(() async {
        await liveService.dispose();
        container.dispose();
      });

      final latestSub = container.listen(latestProvider('node-001'), (_, __) {});
      final alertsSub = container.listen(alertsProvider, (_, __) {});
      addTearDown(() {
        latestSub.close();
        alertsSub.close();
      });

      await container.read(latestProvider('node-001').notifier).refresh();
      await container.read(alertsProvider.notifier).refresh();

      await liveService.connect();
      expect(connectedUri.toString(), 'wss://agri.example.com/ws/live?token=jwt-token-xyz');
      expect(liveService.currentState, LiveConnectionState.connected);

      // Server ping -> client pong
      fakeChannel.pushServerMessage('{"type":"ping"}');
      await Future<void>.delayed(Duration.zero);
      expect(fakeChannel._sink.sentMessages, contains('{"type":"pong"}'));

      // TelemetryEvent merges moisture while preserving existing pH
      fakeChannel.pushServerMessage(jsonEncode({
        'type': 'telemetry',
        'device_id': 'node-001',
        'data': {'moisture': 44.5},
        'ts': 1733800000,
      }));
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final reading = container.read(latestProvider('node-001')).valueOrNull;
      expect(reading, isNotNull);
      expect(reading!.moisture, 44.5);
      expect(reading.ph, 6.5);

      // Duplicate AlertEvent with same id is ignored
      final alertMsg = jsonEncode({
        'type': 'alert',
        'data': {
          'id': 99,
          'device_id': 'node-001',
          'message': 'Moisture low',
          'value': 18.0,
          'created_at': '2026-12-11T10:05:00Z',
        },
      });
      fakeChannel.pushServerMessage(alertMsg);
      fakeChannel.pushServerMessage(alertMsg);
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final alerts = container.read(alertsProvider).valueOrNull!;
      expect(alerts.length, 1);
      expect(alerts.first.id, 99);
      expect(container.read(unreadAlertCountProvider), 1);

      // Close with 4401 -> offline + onUnauthorized, no reconnect
      await fakeChannel.closeFromServer(4401);
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(unauthorizedCount, 1);
      expect(liveService.currentState, LiveConnectionState.offline);
    });

    test('AppConfig.wsUrlFor upgrades https to wss automatically', () {
      expect(AppConfig.wsUrlFor('https://agri.example.com'), 'wss://agri.example.com/ws/live');
      expect(AppConfig.wsUrlFor('http://10.0.2.2:8000'), 'ws://10.0.2.2:8000/ws/live');
      expect(AppConfig.wsUrl.startsWith('ws://') || AppConfig.wsUrl.startsWith('wss://'), isTrue);
    });
  });
}

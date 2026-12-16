import 'package:flutter_test/flutter_test.dart';
import 'package:agri_robot_app/core/api_client.dart';
import 'package:agri_robot_app/core/push/push_service.dart';
import 'package:agri_robot_app/core/storage/token_storage.dart';

class _FakeTokenStorage extends TokenStorage {
  String? lastPushToken;
  bool prompted = false;
  bool denied = false;

  @override
  Future<void> saveLastPushToken(String token) async => lastPushToken = token;

  @override
  Future<String?> readLastPushToken() async => lastPushToken;

  @override
  Future<void> deleteLastPushToken() async => lastPushToken = null;

  @override
  Future<void> savePermissionPrompted(bool value) async => prompted = value;

  @override
  Future<bool> readPermissionPrompted() async => prompted;

  @override
  Future<void> savePermissionDenied(bool value) async => denied = value;

  @override
  Future<bool> readPermissionDenied() async => denied;
}

class _FakePushApiClient extends ApiClient {
  _FakePushApiClient(super.storage);

  final List<String> registeredTokens = [];
  final List<String> unregisteredTokens = [];

  @override
  Future<void> registerPushToken({
    required String token,
    required String platform,
    String? deviceLabel,
  }) async {
    registeredTokens.add(token);
  }

  @override
  Future<void> unregisterPushToken(String token) async {
    unregisteredTokens.add(token);
  }
}

void main() {
  group('PushRouteValidator', () {
    test('allows /alerts, /map, /schedules, /operations, /fields, /missions, /robot/<id>, and /device/<id>', () {
      expect(PushRouteValidator.isAllowed('/alerts'), isTrue);
      expect(PushRouteValidator.isAllowed('/map'), isTrue);
      expect(PushRouteValidator.isAllowed('/schedules'), isTrue);
      expect(PushRouteValidator.isAllowed('/operations'), isTrue);
      expect(PushRouteValidator.isAllowed('/fields'), isTrue);
      expect(PushRouteValidator.isAllowed('/missions'), isTrue);
      expect(PushRouteValidator.isAllowed('/robot/rover-01'), isTrue);
      expect(PushRouteValidator.isAllowed('/device/node_001.a'), isTrue);
      expect(PushRouteValidator.sanitize('/robot/r1'), '/robot/r1');
    });

    test('blocks invalid, empty, external, or unknown routes', () {
      expect(PushRouteValidator.isAllowed(null), isFalse);
      expect(PushRouteValidator.isAllowed(''), isFalse);
      expect(PushRouteValidator.isAllowed('/login'), isFalse);
      expect(PushRouteValidator.isAllowed('/dashboard'), isFalse);
      expect(PushRouteValidator.isAllowed('/robot/'), isFalse);
      expect(PushRouteValidator.isAllowed('/robot/a/b'), isFalse);
      expect(PushRouteValidator.isAllowed('https://evil.example/alerts'), isFalse);
      expect(PushRouteValidator.sanitize('/login'), isNull);
    });
  });

  group('RecentAlertTracker', () {
    test('suppresses duplicate alert IDs and respects bounded capacity', () {
      final tracker = RecentAlertTracker(maxEntries: 2);

      expect(tracker.markIfNew(10), isTrue);
      expect(tracker.markIfNew(10), isFalse);
      expect(tracker.markIfNew(11), isTrue);
      expect(tracker.markIfNew(12), isTrue); // evicts 10

      expect(tracker.hasSeen(10), isFalse);
      expect(tracker.markIfNew(10), isTrue);
    });
  });

  group('PushService permission prompt & token registration', () {
    test('asks permission only once when declined or requested', () async {
      final storage = _FakeTokenStorage();
      final api = _FakePushApiClient(storage);
      final service = PushService(storage: storage, apiClient: api);
      addTearDown(service.dispose);

      expect(await service.shouldPromptPermission(), isTrue);

      await service.markPermissionPromptDeclined();
      expect(storage.prompted, isTrue);
      expect(storage.denied, isTrue);
      expect(await service.shouldPromptPermission(), isFalse);

      // Fresh storage: requestPermission also marks prompted=true
      final storage2 = _FakeTokenStorage();
      final service2 = PushService(storage: storage2, apiClient: api);
      addTearDown(service2.dispose);
      await service2.requestPermission();
      expect(storage2.prompted, isTrue);
      expect(await service2.shouldPromptPermission(), isFalse);
    });

    test('skips duplicate token registration and unregisters on logout', () async {
      final storage = _FakeTokenStorage();
      final api = _FakePushApiClient(storage);
      final service = PushService(storage: storage, apiClient: api);
      addTearDown(service.dispose);

      await service.registerToken(overrideToken: 'fcm-abc');
      await service.registerToken(overrideToken: 'fcm-abc');
      expect(api.registeredTokens, ['fcm-abc']);
      expect(service.state.tokenRegistered, isTrue);

      await service.unregisterToken();
      expect(api.unregisteredTokens, ['fcm-abc']);
      expect(storage.lastPushToken, isNull);
      expect(service.state.tokenRegistered, isFalse);
    });
  });
}

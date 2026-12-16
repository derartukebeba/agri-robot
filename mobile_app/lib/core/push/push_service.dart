import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../firebase_options.dart';
import '../api_client.dart';
import '../storage/token_storage.dart';
import '../theme/app_colors.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kDebugMode) {
    debugPrint('Handled background push message: ${message.messageId}');
  }
}

enum PushPermissionStatus { unknown, granted, denied }

class PushState {
  const PushState({
    this.permissionStatus = PushPermissionStatus.unknown,
    this.tokenRegistered = false,
  });

  final PushPermissionStatus permissionStatus;
  final bool tokenRegistered;

  PushState copyWith({
    PushPermissionStatus? permissionStatus,
    bool? tokenRegistered,
  }) {
    return PushState(
      permissionStatus: permissionStatus ?? this.permissionStatus,
      tokenRegistered: tokenRegistered ?? this.tokenRegistered,
    );
  }
}

class PushRouteValidator {
  PushRouteValidator._();

  static final RegExp _idRoutePattern = RegExp(r'^/(robot|device)/[A-Za-z0-9._-]+$');

  static bool isAllowed(String? route) {
    if (route == null || route.isEmpty) return false;
    if (route == '/alerts' ||
        route == '/map' ||
        route == '/schedules' ||
        route == '/operations' ||
        route == '/fields' ||
        route == '/missions') {
      return true;
    }
    return _idRoutePattern.hasMatch(route);
  }

  static String? sanitize(String? route) => isAllowed(route) ? route : null;
}

class RecentAlertTracker {
  RecentAlertTracker({this.maxEntries = 100});

  final int maxEntries;
  final Queue<int> _order = Queue<int>();
  final Set<int> _seen = <int>{};

  bool hasSeen(int alertId) => _seen.contains(alertId);

  /// Records [alertId] and returns true if it was not recently shown.
  bool markIfNew(int alertId) {
    if (_seen.contains(alertId)) return false;
    _seen.add(alertId);
    _order.addLast(alertId);
    while (_order.length > maxEntries) {
      final oldest = _order.removeFirst();
      _seen.remove(oldest);
    }
    return true;
  }

  void markShown(int alertId) {
    markIfNew(alertId);
  }
}

class PushService {
  PushService({
    required TokenStorage storage,
    required ApiClient apiClient,
    RecentAlertTracker? alertTracker,
    void Function(PushState state)? onStateChanged,
  })  : _storage = storage,
        _apiClient = apiClient,
        _alertTracker = alertTracker ?? RecentAlertTracker(),
        _onStateChanged = onStateChanged;

  static const String alertsChannelId = 'alerts_high';
  static const String alertsChannelName = 'Soil & Crop Alerts';
  static const String robotChannelId = 'robot_events';
  static const String robotChannelName = 'Robot Events';
  static const MethodChannel _systemSettingsChannel =
      MethodChannel('agri_robot/system_settings');

  final TokenStorage _storage;
  final ApiClient _apiClient;
  final RecentAlertTracker _alertTracker;
  final void Function(PushState state)? _onStateChanged;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final StreamController<String> _routeTapController =
      StreamController<String>.broadcast();

  PushState _state = const PushState();
  bool _initialized = false;
  bool _firebaseReady = false;
  bool _authenticated = false;
  String? _pendingRoute;

  StreamSubscription<RemoteMessage>? _foregroundSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  StreamSubscription<String>? _tokenRefreshSub;

  PushState get state => _state;
  Stream<String> get tappedRoutes => _routeTapController.stream;

  String? consumePendingRoute() {
    final route = _pendingRoute;
    _pendingRoute = null;
    return route;
  }

  void markAlertShown(int alertId) {
    _alertTracker.markShown(alertId);
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    await _initLocalNotifications();

    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _firebaseReady = true;
    } catch (e) {
      _log('Firebase initialization skipped: $e');
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _foregroundSub = FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
      _tokenRefreshSub = messaging.onTokenRefresh.listen(_handleTokenRefresh);

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _handleMessageTap(initialMessage);
      }

      await refreshPermissionStatus();
    } catch (e) {
      _log('Push setup error: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    try {
      const androidInit = AndroidInitializationSettings('ic_notification');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _localNotifications.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload == null || payload.isEmpty) return;
          try {
            final data = jsonDecode(payload);
            if (data is Map) {
              _emitRouteFromData(Map<String, dynamic>.from(data));
            }
          } catch (e) {
            _log('Invalid notification payload: $e');
          }
        },
      );

      final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            alertsChannelId,
            alertsChannelName,
            description: 'High-priority alerts for soil moisture, pH, and crop health.',
            importance: Importance.high,
            playSound: true,
          ),
        );
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            robotChannelId,
            robotChannelName,
            description: 'Robot status, offline alerts, and task completions.',
            importance: Importance.defaultImportance,
          ),
        );
      }
    } catch (e) {
      _log('Local notifications init error: $e');
    }
  }

  Future<bool> shouldPromptPermission() async {
    try {
      final prompted = await _storage.readPermissionPrompted();
      final denied = await _storage.readPermissionDenied();
      if (prompted || denied) return false;
      final current = await refreshPermissionStatus();
      return current != PushPermissionStatus.granted;
    } catch (e) {
      _log('Permission check error: $e');
      return false;
    }
  }

  Future<void> markPermissionPromptDeclined() async {
    try {
      await _storage.savePermissionPrompted(true);
      await _storage.savePermissionDenied(true);
      _updateState(_state.copyWith(permissionStatus: PushPermissionStatus.denied));
    } catch (e) {
      _log('Failed saving declined state: $e');
    }
  }

  Future<PushPermissionStatus> refreshPermissionStatus() async {
    if (!_firebaseReady) return _state.permissionStatus;
    try {
      final settings = await FirebaseMessaging.instance.getNotificationSettings();
      final mapped = _mapAuthorizationStatus(settings.authorizationStatus);
      _updateState(_state.copyWith(permissionStatus: mapped));
      return mapped;
    } catch (e) {
      _log('Failed reading permission status: $e');
      return _state.permissionStatus;
    }
  }

  Future<PushPermissionStatus> requestPermission() async {
    try {
      await _storage.savePermissionPrompted(true);
    } catch (_) {}

    if (!_firebaseReady) {
      return _state.permissionStatus;
    }

    try {
      final androidPlugin = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();

      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      final status = _mapAuthorizationStatus(settings.authorizationStatus);
      await _storage.savePermissionDenied(status == PushPermissionStatus.denied);
      _updateState(_state.copyWith(permissionStatus: status));

      if (status == PushPermissionStatus.granted && _authenticated) {
        await registerToken();
      }
      return status;
    } catch (e) {
      _log('Request permission error: $e');
      return _state.permissionStatus;
    }
  }

  Future<void> syncAfterAuth({required bool authenticated}) async {
    _authenticated = authenticated;
    if (!authenticated) return;
    final status = await refreshPermissionStatus();
    if (status == PushPermissionStatus.granted) {
      await registerToken();
    }
  }

  Future<void> registerToken({String? overrideToken}) async {
    if (!_firebaseReady && overrideToken == null) return;
    try {
      final token = overrideToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;

      final lastToken = await _storage.readLastPushToken();
      if (lastToken == token) {
        _updateState(_state.copyWith(tokenRegistered: true));
        return;
      }

      await _apiClient.registerPushToken(
        token: token,
        platform: _platformName(),
      );
      await _storage.saveLastPushToken(token);
      _updateState(_state.copyWith(tokenRegistered: true));
    } catch (e) {
      _log('Register push token error: $e');
    }
  }

  Future<void> unregisterToken() async {
    _authenticated = false;
    try {
      final lastToken = await _storage.readLastPushToken();
      final fcmToken = _firebaseReady ? await FirebaseMessaging.instance.getToken() : null;
      final tokenToDelete = lastToken ?? fcmToken;
      if (tokenToDelete != null && tokenToDelete.isNotEmpty) {
        await _apiClient.unregisterPushToken(tokenToDelete);
      }
    } catch (e) {
      _log('Unregister push token error: $e');
    }

    try {
      if (_firebaseReady) {
        await FirebaseMessaging.instance.deleteToken();
      }
      await _storage.deleteLastPushToken();
    } catch (e) {
      _log('Local FCM token delete error: $e');
    }
    _updateState(_state.copyWith(tokenRegistered: false));
  }

  Future<void> openSystemSettings() async {
    try {
      await _systemSettingsChannel.invokeMethod('openNotificationSettings');
    } catch (e) {
      _log('Open system settings error: $e');
    }
  }

  Future<void> clearNotificationsAndBadge() async {
    try {
      await _localNotifications.cancelAll();
    } catch (e) {
      _log('Clear notifications error: $e');
    }
  }

  Future<void> _handleTokenRefresh(String newToken) async {
    if (!_authenticated) return;
    await registerToken(overrideToken: newToken);
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    try {
      final data = message.data;
      final alertId = int.tryParse('${data['alert_id'] ?? ''}');
      if (alertId != null && !_alertTracker.markIfNew(alertId)) {
        return;
      }

      final isRobot = data['type'] == 'robot';
      final channelId = isRobot ? robotChannelId : alertsChannelId;
      final channelName = isRobot ? robotChannelName : alertsChannelName;
      final title = message.notification?.title ??
          (isRobot ? 'Robot update' : 'Field alert');
      final body = message.notification?.body ??
          (data['message']?.toString() ?? 'Tap to view details.');

      await _localNotifications.show(
        alertId ?? message.hashCode,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            importance: isRobot ? Importance.defaultImportance : Importance.high,
            priority: isRobot ? Priority.defaultPriority : Priority.high,
            icon: 'ic_notification',
            color: AppColors.forestGreen,
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(data),
      );
    } catch (e) {
      _log('Foreground push display error: $e');
    }
  }

  void _handleMessageTap(RemoteMessage message) {
    _emitRouteFromData(message.data);
  }

  void _emitRouteFromData(Map<String, dynamic> data) {
    final route = PushRouteValidator.sanitize(data['route']?.toString());
    if (route == null) return;
    _pendingRoute = route;
    if (!_routeTapController.isClosed) {
      _routeTapController.add(route);
    }
  }

  PushPermissionStatus _mapAuthorizationStatus(AuthorizationStatus status) {
    switch (status) {
      case AuthorizationStatus.authorized:
      case AuthorizationStatus.provisional:
        return PushPermissionStatus.granted;
      case AuthorizationStatus.denied:
        return PushPermissionStatus.denied;
      case AuthorizationStatus.notDetermined:
        return PushPermissionStatus.unknown;
    }
  }

  String _platformName() {
    switch (defaultTargetPlatform) {
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
        return 'ios';
      default:
        return 'android';
    }
  }

  void _updateState(PushState next) {
    _state = next;
    _onStateChanged?.call(next);
  }

  void _log(String message) {
    if (kDebugMode) {
      debugPrint('[PushService] $message');
    }
  }

  Future<void> dispose() async {
    await _foregroundSub?.cancel();
    await _openedAppSub?.cancel();
    await _tokenRefreshSub?.cancel();
    await _routeTapController.close();
  }
}

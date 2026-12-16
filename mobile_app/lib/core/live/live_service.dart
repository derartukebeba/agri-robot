import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../storage/token_storage.dart';
import 'live_event.dart';

enum LiveConnectionState {
  connecting,
  connected,
  reconnecting,
  offline,
}

typedef WebSocketChannelFactory = WebSocketChannel Function(Uri uri);

class ReconnectBackoff {
  ReconnectBackoff({
    this.maxSeconds = 30,
    Random? random,
  }) : _random = random ?? Random();

  final int maxSeconds;
  final Random _random;
  int _attempt = 0;

  int get attempt => _attempt;

  Duration baseDelayForAttempt(int attemptIndex) {
    final seconds = min(maxSeconds, 1 << min(attemptIndex, 10));
    return Duration(seconds: seconds);
  }

  Duration nextDelay({bool withJitter = true}) {
    final base = baseDelayForAttempt(_attempt);
    _attempt++;
    if (!withJitter) return base;
    final jitterMs = _random.nextInt(500);
    final totalMs = min(maxSeconds * 1000, base.inMilliseconds + jitterMs);
    return Duration(milliseconds: totalMs);
  }

  void reset() {
    _attempt = 0;
  }
}

class LiveService {
  LiveService({
    required TokenStorage tokenStorage,
    required String wsBaseUrl,
    WebSocketChannelFactory? channelFactory,
    void Function()? onUnauthorized,
    void Function()? onReconnected,
    Duration deadConnectionTimeout = const Duration(seconds: 60),
    Duration throttleInterval = const Duration(seconds: 1),
    ReconnectBackoff? backoff,
  })  : _tokenStorage = tokenStorage,
        _wsBaseUrl = wsBaseUrl,
        _channelFactory = channelFactory ?? WebSocketChannel.connect,
        _onUnauthorized = onUnauthorized,
        _onReconnected = onReconnected,
        _deadConnectionTimeout = deadConnectionTimeout,
        _throttleInterval = throttleInterval,
        _backoff = backoff ?? ReconnectBackoff();

  static const int unauthorizedCloseCode = 4401;

  final TokenStorage _tokenStorage;
  String _wsBaseUrl;
  final WebSocketChannelFactory _channelFactory;

  void setWsBaseUrl(String wsBaseUrl) {
    _wsBaseUrl = wsBaseUrl;
  }
  final void Function()? _onUnauthorized;
  final void Function()? _onReconnected;
  final Duration _deadConnectionTimeout;
  final Duration _throttleInterval;
  final ReconnectBackoff _backoff;

  final _eventController = StreamController<LiveEvent>.broadcast();
  final _stateController = StreamController<LiveConnectionState>.broadcast();

  LiveConnectionState _currentState = LiveConnectionState.offline;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  Timer? _deadTimer;

  bool _shouldConnect = false;
  bool _hasConnectedOnce = false;
  bool _disposed = false;
  DateTime? _lastMessageAt;

  // Per-device throttling state for telemetry/status bursts.
  final Map<String, DateTime> _lastDeviceEmit = {};
  final Map<String, Timer> _pendingDeviceTimers = {};
  final Map<String, LiveEvent> _pendingDeviceEvents = {};

  Stream<LiveEvent> get events => _eventController.stream;
  Stream<LiveConnectionState> get connectionStates => _stateController.stream;
  LiveConnectionState get currentState => _currentState;
  DateTime? get lastMessageAt => _lastMessageAt;

  Future<void> connect() async {
    if (_disposed) return;
    _shouldConnect = true;
    if (_channel != null ||
        _currentState == LiveConnectionState.connecting ||
        _currentState == LiveConnectionState.connected) {
      return;
    }

    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    final token = await _tokenStorage.readToken();
    if (_disposed || !_shouldConnect) return;
    if (token == null || token.isEmpty) {
      _setState(LiveConnectionState.offline);
      return;
    }

    _setState(
      _hasConnectedOnce
          ? LiveConnectionState.reconnecting
          : LiveConnectionState.connecting,
    );

    final parsed = Uri.parse(_wsBaseUrl);
    final scheme = parsed.scheme == 'https'
        ? 'wss'
        : (parsed.scheme == 'http' ? 'ws' : parsed.scheme);
    final uri = parsed.replace(scheme: scheme, queryParameters: {'token': token});
    WebSocketChannel? channel;
    try {
      channel = _channelFactory(uri);
      _channel = channel;

      // Attach listener before awaiting ready so fake/sync channels never miss events.
      _subscription = channel.stream.listen(
        (raw) => _handleMessage(channel!, raw),
        onError: (_) => _handleDisconnect(channel!),
        onDone: () => _handleDisconnect(channel!),
        cancelOnError: false,
      );

      await channel.ready;
      if (_disposed || !_shouldConnect || _channel != channel) {
        await _closeChannel(channel);
        return;
      }

      final isReconnect = _hasConnectedOnce;
      _hasConnectedOnce = true;
      _backoff.reset();
      _setState(LiveConnectionState.connected);
      _resetDeadTimer(channel);

      if (isReconnect) {
        _onReconnected?.call();
      }
    } catch (_) {
      await _handleDisconnect(channel);
    }
  }

  void sendSubscribe(List<String> deviceIds) {
    sendJson({'type': 'subscribe', 'device_ids': deviceIds});
  }

  bool sendJson(Map<String, dynamic> payload) {
    final channel = _channel;
    if (channel == null || _currentState != LiveConnectionState.connected) {
      return false;
    }
    try {
      channel.sink.add(jsonEncode(payload));
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> reconnectNow() async {
    if (_disposed) return;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _backoff.reset();
    await _teardownSocket();
    await connect();
  }

  Future<void> disconnect({bool resetSession = false}) async {
    _shouldConnect = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _clearThrottleTimers();
    if (resetSession) {
      _hasConnectedOnce = false;
      _backoff.reset();
    }
    await _teardownSocket();
    if (!_disposed) {
      _setState(LiveConnectionState.offline);
    }
  }

  void _handleMessage(WebSocketChannel channel, dynamic raw) {
    if (_disposed || _channel != channel) return;
    _lastMessageAt = DateTime.now();
    _resetDeadTimer(channel);

    if (LiveEvent.isPing(raw)) {
      try {
        channel.sink.add(jsonEncode({'type': 'pong'}));
      } catch (_) {}
      return;
    }

    final event = LiveEvent.tryParse(raw);
    if (event == null) return;

    if (event is TelemetryEvent) {
      _emitThrottled('telemetry:${event.deviceId}', event);
    } else if (event is StatusEvent) {
      _emitThrottled('status:${event.deviceId}', event);
    } else {
      if (!_eventController.isClosed) {
        _eventController.add(event);
      }
    }
  }

  void _emitThrottled(String key, LiveEvent event) {
    if (_throttleInterval <= Duration.zero) {
      if (!_eventController.isClosed) _eventController.add(event);
      return;
    }

    final now = DateTime.now();
    final last = _lastDeviceEmit[key];
    if (last == null || now.difference(last) >= _throttleInterval) {
      _lastDeviceEmit[key] = now;
      _pendingDeviceTimers.remove(key)?.cancel();
      _pendingDeviceEvents.remove(key);
      if (!_eventController.isClosed) _eventController.add(event);
      return;
    }

    _pendingDeviceEvents[key] = event;
    if (_pendingDeviceTimers.containsKey(key)) return;

    final remaining = _throttleInterval - now.difference(last);
    _pendingDeviceTimers[key] = Timer(remaining, () {
      _pendingDeviceTimers.remove(key);
      final pending = _pendingDeviceEvents.remove(key);
      if (pending != null && !_disposed && !_eventController.isClosed) {
        _lastDeviceEmit[key] = DateTime.now();
        _eventController.add(pending);
      }
    });
  }

  void _resetDeadTimer(WebSocketChannel channel) {
    _deadTimer?.cancel();
    _deadTimer = Timer(_deadConnectionTimeout, () {
      if (_disposed || _channel != channel) return;
      _handleDisconnect(channel);
    });
  }

  Future<void> _handleDisconnect(WebSocketChannel? channel) async {
    if (_disposed) return;
    if (channel != null && _channel != null && _channel != channel) return;

    final closeCode = channel?.closeCode;
    await _teardownSocket();

    if (closeCode == unauthorizedCloseCode) {
      _shouldConnect = false;
      _hasConnectedOnce = false;
      _backoff.reset();
      _setState(LiveConnectionState.offline);
      _onUnauthorized?.call();
      return;
    }

    if (!_shouldConnect) {
      _setState(LiveConnectionState.offline);
      return;
    }

    _setState(LiveConnectionState.reconnecting);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (_disposed || !_shouldConnect) return;
    _reconnectTimer?.cancel();
    final delay = _backoff.nextDelay();
    _reconnectTimer = Timer(delay, () {
      if (!_disposed && _shouldConnect) {
        connect();
      }
    });
  }

  Future<void> _teardownSocket() async {
    _deadTimer?.cancel();
    _deadTimer = null;
    final sub = _subscription;
    _subscription = null;
    final ch = _channel;
    _channel = null;
    await sub?.cancel();
    await _closeChannel(ch);
  }

  Future<void> _closeChannel(WebSocketChannel? channel) async {
    if (channel == null) return;
    try {
      await channel.sink.close();
    } catch (_) {}
  }

  void _clearThrottleTimers() {
    for (final timer in _pendingDeviceTimers.values) {
      timer.cancel();
    }
    _pendingDeviceTimers.clear();
    _pendingDeviceEvents.clear();
  }

  void _setState(LiveConnectionState next) {
    if (_currentState == next || _disposed) return;
    _currentState = next;
    if (!_stateController.isClosed) {
      _stateController.add(next);
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    await disconnect(resetSession: true);
    await _eventController.close();
    await _stateController.close();
  }
}

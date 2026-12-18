import 'package:flutter/foundation.dart';

class AppConfig {
  static const _configuredApiBase = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get apiBase {
    if (_configuredApiBase.isNotEmpty) return _configuredApiBase;
    return kIsWeb ? 'http://127.0.0.1:8000' : 'http://10.0.2.2:8000';
  }

  static String get wsUrl => wsUrlFor(apiBase);

  static String wsUrlFor(String baseUrl) {
    final uri = Uri.parse(baseUrl);
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    return uri.replace(scheme: scheme, path: '/ws/live').toString();
  }
}

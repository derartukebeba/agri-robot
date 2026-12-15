import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  const TokenStorage([this._storage = const FlutterSecureStorage()]);

  static const _tokenKey = 'token';
  static const _serverUrlKey = 'server_url';
  static const _pushTokenKey = 'last_push_token';
  static const _pushPromptedKey = 'push_permission_prompted';
  static const _pushDeniedKey = 'push_permission_denied';

  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  Future<void> saveServerUrl(String url) => _storage.write(key: _serverUrlKey, value: url);

  Future<String?> readServerUrl() => _storage.read(key: _serverUrlKey);

  Future<void> saveLastPushToken(String token) =>
      _storage.write(key: _pushTokenKey, value: token);

  Future<String?> readLastPushToken() => _storage.read(key: _pushTokenKey);

  Future<void> deleteLastPushToken() => _storage.delete(key: _pushTokenKey);

  Future<void> savePermissionPrompted(bool value) =>
      _storage.write(key: _pushPromptedKey, value: value.toString());

  Future<bool> readPermissionPrompted() async =>
      (await _storage.read(key: _pushPromptedKey)) == 'true';

  Future<void> savePermissionDenied(bool value) =>
      _storage.write(key: _pushDeniedKey, value: value.toString());

  Future<bool> readPermissionDenied() async =>
      (await _storage.read(key: _pushDeniedKey)) == 'true';
}

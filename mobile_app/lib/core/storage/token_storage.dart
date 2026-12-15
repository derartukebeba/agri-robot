import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  const TokenStorage([this._storage = const FlutterSecureStorage()]);

  static const _tokenKey = 'token';
  static const _serverUrlKey = 'server_url';
  final FlutterSecureStorage _storage;

  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  Future<void> saveServerUrl(String url) => _storage.write(key: _serverUrlKey, value: url);

  Future<String?> readServerUrl() => _storage.read(key: _serverUrlKey);
}

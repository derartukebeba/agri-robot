import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';
import '../alerts/alerts_controller.dart';

enum AuthStatus { loading, authenticated, unauthenticated }

final authControllerProvider = StateNotifierProvider<AuthController, AuthStatus>(
  (ref) => AuthController(ref),
);

class AuthController extends StateNotifier<AuthStatus> {
  AuthController(this._ref) : super(AuthStatus.loading) {
    _restoreSession();
  }

  final Ref _ref;

  Future<void> _restoreSession() async {
    final token = await _ref.read(tokenStorageProvider).readToken();
    if (!mounted) return;
    state = (token != null && token.isNotEmpty)
        ? AuthStatus.authenticated
        : AuthStatus.unauthenticated;
  }

  Future<void> login(String email, String password) async {
    await _ref.read(apiProvider).login(email, password);
    if (mounted) state = AuthStatus.authenticated;
  }

  Future<void> register(String name, String email, String password) async {
    await _ref.read(apiProvider).register(name, email, password);
    if (mounted) state = AuthStatus.authenticated;
  }

  Future<void> logout() async {
    await _ref.read(pushServiceProvider).unregisterToken();
    await _ref.read(liveServiceProvider).disconnect(resetSession: true);
    await _ref.read(tokenStorageProvider).deleteToken();
    await _ref.read(offlineCacheServiceProvider).clearAll();
    _invalidateUserData();
    if (mounted) state = AuthStatus.unauthenticated;
  }

  void forceLogout() {
    _ref.read(liveServiceProvider).disconnect(resetSession: true);
    unawaited(_ref.read(offlineCacheServiceProvider).clearAll());
    _invalidateUserData();
    if (mounted) state = AuthStatus.unauthenticated;
  }

  void _invalidateUserData() {
    _ref.invalidate(devicesProvider);
    _ref.invalidate(devicesFreshnessProvider);
    _ref.invalidate(devicesLastUpdatedProvider);
    _ref.invalidate(robotStatusProvider);
    _ref.invalidate(alertsProvider);
    _ref.invalidate(alertsControllerProvider);
    _ref.invalidate(alertRulesControllerProvider);
  }
}

class AuthValidators {
  AuthValidators._();

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? name(String? value, [AppLocalizations? l10n]) {
    if (value == null || value.trim().isEmpty) {
      return l10n?.authValEnterName ?? 'Please enter your name';
    }
    return null;
  }

  static String? email(String? value, [AppLocalizations? l10n]) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return l10n?.authValEnterEmail ?? 'Please enter your email';
    }
    if (!_emailRegex.hasMatch(text)) {
      return l10n?.authValValidEmail ?? 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value, [AppLocalizations? l10n]) {
    if (value == null || value.length < 6) {
      return l10n?.authValPasswordLength ??
          'Password must be at least 6 characters';
    }
    return null;
  }

  static String? confirmPassword(
    String? value,
    String password, [
    AppLocalizations? l10n,
  ]) {
    if (value == null || value.isEmpty) {
      return l10n?.authValConfirmPassword ?? 'Please confirm your password';
    }
    if (value != password) {
      return l10n?.authValPasswordsMismatch ?? 'Passwords do not match';
    }
    return null;
  }
}

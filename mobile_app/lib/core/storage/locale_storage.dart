import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLanguageOption {
  const AppLanguageOption({
    required this.code,
    required this.nativeName,
    required this.flag,
  });

  final String code;
  final String nativeName;
  final String flag;

  Locale get locale => Locale(code);
}

class LocaleStorage {
  LocaleStorage({SharedPreferences? prefs}) : _prefs = prefs;

  static const String localeKey = 'app_locale';
  static const String defaultLocaleCode = 'en';

  static const List<AppLanguageOption> supportedOptions = [
    AppLanguageOption(code: 'en', nativeName: 'English', flag: '🇬🇧'),
    AppLanguageOption(code: 'am', nativeName: 'አማርኛ', flag: '🇪🇹'),
    AppLanguageOption(code: 'om', nativeName: 'Afaan Oromoo', flag: '🇪🇹'),
  ];

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('am'),
    Locale('om'),
  ];

  final SharedPreferences? _prefs;

  static bool isSupported(String? code) {
    return code == 'en' || code == 'am' || code == 'om';
  }

  static String normalizeCode(String? code) {
    if (code == null || code.trim().isEmpty) return defaultLocaleCode;
    final base = code.trim().split(RegExp(r'[-_]')).first.toLowerCase();
    return isSupported(base) ? base : defaultLocaleCode;
  }

  Future<String> readLocaleCode() async {
    try {
      final prefs = _prefs ?? await SharedPreferences.getInstance();
      final saved = prefs.getString(localeKey);
      if (isSupported(saved)) return saved!;
    } catch (_) {}
    return defaultLocaleCode;
  }

  Future<void> saveLocaleCode(String code) async {
    if (!isSupported(code)) {
      throw ArgumentError.value(code, 'code', 'Unsupported locale code');
    }
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(localeKey, code);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/locale_storage.dart';

final localeStorageProvider = Provider<LocaleStorage>((_) => LocaleStorage());

final localeControllerProvider =
    StateNotifierProvider<LocaleController, Locale>(
  (ref) => LocaleController(ref.read(localeStorageProvider)),
);

class LocaleController extends StateNotifier<Locale> {
  LocaleController(this._storage, {Locale? initialLocale})
      : super(initialLocale ?? const Locale(LocaleStorage.defaultLocaleCode)) {
    if (initialLocale == null) {
      loadSavedLocale();
    }
  }

  final LocaleStorage _storage;

  Future<void> loadSavedLocale() async {
    final code = await _storage.readLocaleCode();
    if (!mounted) return;
    if (state.languageCode != code) {
      state = Locale(code);
    }
  }

  Future<void> setLocale(String languageCode) async {
    if (!LocaleStorage.isSupported(languageCode)) return;
    state = Locale(languageCode);
    await _storage.saveLocaleCode(languageCode);
  }
}

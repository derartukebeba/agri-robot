# Task #8 — AGRI-BOT Multilingual Localization (EN / AM / OM) & Offline Sensor Support

This document describes the localization, offline caching, safety guarantees, and multilingual Help Center implementation added to `mobile_app/`.

---

## 1. Supported Languages & Localization Architecture

AGRI-BOT supports **three languages** using Flutter's official `flutter_localizations` + `intl` + ARB code-generation pipeline:

| Language | Native Label | Locale Code | ARB File |
|---|---|---|---|
| English *(default)* | English | `en` | `mobile_app/lib/l10n/app_en.arb` |
| Amharic | አማርኛ | `am` | `mobile_app/lib/l10n/app_am.arb` |
| Afaan Oromoo | Afaan Oromoo | `om` | `mobile_app/lib/l10n/app_om.arb` |

### Why custom Material/Cupertino delegates exist for Afaan Oromoo (`om`)
Flutter's built-in `GlobalMaterialLocalizations` and `GlobalCupertinoLocalizations` do not yet bundle translations for `om`. To ensure `MaterialApp`, date/time pickers, `SegmentedButton`, dialogs, and `Scaffold` widgets work cleanly when `Locale('om')` is active without throwing delegate errors:
- `mobile_app/lib/core/l10n/oromo_material_localizations.dart` provides `OromoMaterialLocalizationsDelegate` and `OromoCupertinoLocalizationsDelegate`, which handle `Locale('om')` by delegating Material/Cupertino chrome strings to `en` while `AppLocalizations` (`app_localizations_om.dart`) supplies all AGRI-BOT domain UI strings in natural, farmer-friendly Afaan Oromoo.

### Persistence Policy
- Selected language is persisted in `SharedPreferences` under key **`app_locale`** (`mobile_app/lib/core/storage/locale_storage.dart`).
- Managed by Riverpod `localeControllerProvider` (`mobile_app/lib/core/l10n/locale_controller.dart`) and preloaded in `mobile_app/lib/main.dart` before `runApp`.
- Because `LocaleStorage` is separate from `TokenStorage` (`FlutterSecureStorage` for JWT/auth), **the selected language remains active across app restarts, phone reboots, and user logout/login**.
- Unsupported or missing locale codes safely fall back to `'en'`.

### Language Selection Screen
- Route: **`/settings/language`** (`Settings → Language`).
- File: `mobile_app/lib/features/settings/language_screen.dart`.
- Selecting a language updates `localeControllerProvider` immediately across all mounted screens without requiring an app restart.

---

## 2. How to Add or Update Translations

1. Add or edit keys in all three ARB files:
   - `mobile_app/lib/l10n/app_en.arb`
   - `mobile_app/lib/l10n/app_am.arb`
   - `mobile_app/lib/l10n/app_om.arb`
2. Ensure placeholder names (e.g., `{time}`, `{count}`, `{name}`) match identically across all three files.
3. Regenerate the Dart localization classes from `mobile_app/`:
   ```bash
   flutter gen-l10n
d ~/Documents/agri-robot
mkdir -p docs

cat << 'EOF' > mobile_app/lib/features/settings/language_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/l10n/locale_controller.dart';
import '../../core/storage/locale_storage.dart';

class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  String _subtitleFor(String code, BuildContext context) {
    final l10n = context.l10n;
    switch (code) {
      case 'am':
        return l10n.languageAmharicSub;
      case 'om':
        return l10n.languageOromoSub;
      default:
        return l10n.languageEnglishSub;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentLocale = ref.watch(localeControllerProvider);
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.languageScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              l10n.languageScreenSubtitle,
              style: textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withValues(alpha: 0.78),
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < LocaleStorage.supportedOptions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: colors.outline.withValues(alpha: 0.5),
                    ),
                  _LanguageOptionTile(
                    option: LocaleStorage.supportedOptions[i],
                    subtitle: _subtitleFor(
                      LocaleStorage.supportedOptions[i].code,
                      context,
                    ),
                    selected: currentLocale.languageCode ==
                        LocaleStorage.supportedOptions[i].code,
                    onTap: () async {
                      final option = LocaleStorage.supportedOptions[i];
                      await ref
                          .read(localeControllerProvider.notifier)
                          .setLocale(option.code);
                      if (!context.mounted) return;
                      final updatedL10n = context.l10n;
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text(
                              updatedL10n.languageSelectedFeedback(
                                option.nativeName,
                              ),
                            ),
                          ),
                        );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LanguageOptionTile extends StatelessWidget {
  const _LanguageOptionTile({
    required this.option,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final AppLanguageOption option;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      selected: selected,
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? colors.primary.withValues(alpha: 0.14)
              : colors.secondary.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          option.flag,
          style: const TextStyle(fontSize: 22),
        ),
      ),
      title: Text(
        option.nativeName,
        style: textTheme.titleMedium?.copyWith(
          color: selected ? colors.primary : colors.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: textTheme.bodyMedium?.copyWith(
          fontSize: 12,
          color: colors.onSurface.withValues(alpha: 0.72),
        ),
      ),
      trailing: selected
          ? Icon(Icons.check_circle, color: colors.primary)
          : Icon(
              Icons.radio_button_unchecked,
              color: colors.onSurface.withValues(alpha: 0.4),
            ),
      onTap: onTap,
    );
  }
}

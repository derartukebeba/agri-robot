import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agri_robot_app/core/l10n/l10n_extensions.dart';
import 'package:agri_robot_app/core/l10n/locale_controller.dart';
import 'package:agri_robot_app/core/storage/locale_storage.dart';
import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/features/settings/language_screen.dart';
import 'package:agri_robot_app/features/settings/settings_screen.dart';
import 'package:agri_robot_app/l10n/app_localizations.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppLocalizations 3-language support', () {
    test('loads English, Amharic, and Afaan Oromoo translations with exact offline banners', () {
      final en = lookupAppLocalizations(const Locale('en'));
      final am = lookupAppLocalizations(const Locale('am'));
      final om = lookupAppLocalizations(const Locale('om'));

      expect(en.offlineBannerMessage, 'No internet connection. Showing last available readings.');
      expect(am.offlineBannerMessage, 'የኢንተርኔት ግንኙነት የለም። የመጨረሻው የተመዘገበ መረጃ እየታየ ነው።');
      expect(om.offlineBannerMessage, 'Interneetiin hin jiru. Odeeffannoon dhumaa agarsiifamaa jira.');

      expect(en.navDashboard, 'My Field');
      expect(am.navDashboard, 'ማሳዬ');
      expect(om.navDashboard, 'Gabatee Odeeffannoo');

      expect(en.sensorSoilMoisture, 'Soil Moisture');
      expect(am.sensorSoilMoisture, 'የአፈር እርጥበት');
      expect(om.sensorSoilMoisture, 'Jiidhina Biyyee');

      expect(en.helpCenterTitle, 'Help Center');
      expect(am.helpCenterTitle, 'የእርዳታ ማዕከል');
      expect(om.helpCenterTitle, 'Giddugala Gargaarsaa');
    });

    test('OromoMaterialLocalizationsDelegate supports om locale', () {
      expect(
        agriLocalizationsDelegates.any((d) => d.isSupported(const Locale('om'))),
        isTrue,
      );
      expect(
        AppLocalizations.delegate.isSupported(const Locale('om')),
        isTrue,
      );
    });
  });

  group('LocaleStorage & LocaleController persistence', () {
    test('defaults to en, rejects unsupported codes, and persists across restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = LocaleStorage();

      expect(await storage.readLocaleCode(), 'en');
      expect(LocaleStorage.normalizeCode('fr'), 'en');
      expect(LocaleStorage.normalizeCode('om_ET'), 'om');
      expect(LocaleStorage.normalizeCode('am'), 'am');

      await storage.saveLocaleCode('om');
      expect(await storage.readLocaleCode(), 'om');

      // Simulate cold restart with a fresh ProviderContainer reading SharedPreferences.
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await container.read(localeControllerProvider.notifier).loadSavedLocale();
      expect(container.read(localeControllerProvider).languageCode, 'om');

      await container.read(localeControllerProvider.notifier).setLocale('am');
      expect(container.read(localeControllerProvider).languageCode, 'am');

      final containerAfterRestart = ProviderContainer();
      addTearDown(containerAfterRestart.dispose);
      await containerAfterRestart.read(localeControllerProvider.notifier).loadSavedLocale();
      expect(containerAfterRestart.read(localeControllerProvider).languageCode, 'am');
    });
  });

  group('LanguageScreen & SettingsScreen widget localization', () {
    testWidgets('switching to Afaan Oromoo updates UI immediately', (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        ProviderScope(
          child: Consumer(
            builder: (context, ref, _) {
              final locale = ref.watch(localeControllerProvider);
              return MaterialApp(
                theme: lightTheme,
                locale: locale,
                supportedLocales: LocaleStorage.supportedLocales,
                localizationsDelegates: agriLocalizationsDelegates,
                home: const LanguageScreen(),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Language'), findsOneWidget);
      expect(find.text('Afaan Oromoo'), findsOneWidget);
      expect(find.text('አማርኛ'), findsOneWidget);

      await tester.tap(find.text('Afaan Oromoo'));
      await tester.pumpAndSettle();

      expect(find.text('Afaan'), findsOneWidget);
      expect(find.text('Afaan gara Afaan Oromootti jijjiirameera'), findsOneWidget);
    });

    testWidgets('SettingsScreen renders Amharic labels when locale is am', (tester) async {
      SharedPreferences.setMockInitialValues({'app_locale': 'am'});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await container.read(localeControllerProvider.notifier).loadSavedLocale();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: lightTheme,
            locale: const Locale('am'),
            supportedLocales: LocaleStorage.supportedLocales,
            localizationsDelegates: agriLocalizationsDelegates,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('ቅንብሮች'), findsOneWidget);
      expect(find.text('ቋንቋ'), findsOneWidget);
      expect(find.text('የእርዳታ ማዕከል'), findsOneWidget);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agri_robot_app/core/l10n/l10n_extensions.dart';
import 'package:agri_robot_app/core/storage/locale_storage.dart';
import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/features/help/help_center_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('HelpCenterScreen renders all 11 sections in en, am, and om', (tester) async {
    tester.view.physicalSize = const Size(800, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final entry in {
      'en': (
        'Help Center',
        'A. Introduction to AGRI-BOT',
        'I. Offline Operation & Cached Data',
      ),
      'am': (
        'የእርዳታ ማዕከል',
        'ሀ. ስለ AGRI-BOT መግቢያ',
        'ቀ. ከመስመር ውጭ አጠቃቀም እና የተቀመጠ መረጃ',
      ),
      'om': (
        'Giddugala Gargaarsaa',
        'A. Seensa AGRI-BOT',
        'I. Hojii Interneetii Malee fi Kuusaa',
      ),
    }.entries) {
      await tester.pumpWidget(
        MaterialApp(
          key: ValueKey(entry.key),
          theme: lightTheme,
          locale: Locale(entry.key),
          supportedLocales: LocaleStorage.supportedLocales,
          localizationsDelegates: agriLocalizationsDelegates,
          home: const HelpCenterScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(entry.value.$1), findsOneWidget);
      expect(find.text(entry.value.$2), findsOneWidget);
      expect(find.byType(ExpansionTile), findsNWidgets(11));

      await tester.scrollUntilVisible(
        find.text(entry.value.$3),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(entry.value.$3), findsOneWidget);

      // Expand the offline section to confirm body text renders.
      await tester.tap(find.text(entry.value.$3));
      await tester.pumpAndSettle();
    }
  });
}

import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/features/schedules/widgets/weekday_chips.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('WeekdayChips toggles weekday selection and returns sorted days',
      (tester) async {
    var selected = <int>[0, 3]; // Mon, Thu

    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => WeekdayChips(
              selectedWeekdays: selected,
              onChanged: (next) => setState(() => selected = next),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Sun'), findsOneWidget);

    // Tap Tue (index 1) -> adds 1
    await tester.tap(find.widgetWithText(FilterChip, 'Tue'));
    await tester.pumpAndSettle();
    expect(selected, [0, 1, 3]);

    // Tap Mon (index 0) -> removes 0
    await tester.tap(find.widgetWithText(FilterChip, 'Mon'));
    await tester.pumpAndSettle();
    expect(selected, [1, 3]);
  });
}

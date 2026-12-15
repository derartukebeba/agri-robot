import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:agri_robot_app/core/constants/thresholds.dart';
import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/core/widgets/sensor_tile.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('SensorTile renders label, value with unit, missing state, and handles tap',
      (tester) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              SensorTile(
                icon: Icons.water_drop_outlined,
                label: 'Moisture',
                value: '42.3',
                unit: '%',
                status: SensorStatus.normal,
                onTap: () => tapped = true,
              ),
              const SensorTile(
                icon: Icons.science_outlined,
                label: 'pH',
                value: '--',
                unit: '',
                status: SensorStatus.warning,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Moisture'), findsOneWidget);
    expect(find.text('42.3 %'), findsOneWidget);
    expect(find.text('pH'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);

    await tester.tap(find.text('Moisture'));
    await tester.pump();
    expect(tapped, isTrue);
  });
}

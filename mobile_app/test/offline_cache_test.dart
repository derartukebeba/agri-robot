import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:agri_robot_app/core/api_client.dart';
import 'package:agri_robot_app/core/l10n/l10n_extensions.dart';
import 'package:agri_robot_app/core/network/api_exception.dart';
import 'package:agri_robot_app/core/providers.dart';
import 'package:agri_robot_app/core/storage/locale_storage.dart';
import 'package:agri_robot_app/core/storage/offline_cache_service.dart';
import 'package:agri_robot_app/core/storage/token_storage.dart';
import 'package:agri_robot_app/core/theme/app_theme.dart';
import 'package:agri_robot_app/features/dashboard/models/sensor_reading.dart';
import 'package:agri_robot_app/features/dashboard/widgets/offline_status_banner.dart';
import 'package:agri_robot_app/features/robot/models/robot_status.dart';

class _ToggleableApiClient extends ApiClient {
  _ToggleableApiClient() : super(const TokenStorage());

  bool shouldFail = false;
  bool returnEmptyPayload = false;
  SensorReading nextReading = const SensorReading(
    moisture: 48.5,
    ph: 6.4,
    temp: 24.2,
    humidity: 61.0,
    n: 112.0,
    p: 45.0,
    k: 188.0,
    battery: 3.9,
  );

  @override
  Future<SensorReading> latest(String deviceId) async {
    if (shouldFail) {
      throw const ApiException('No internet connection');
    }
    if (returnEmptyPayload) {
      return const SensorReading();
    }
    return nextReading;
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('OfflineCacheService', () {
    test('saves and restores valid sensor readings with timestamp', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = OfflineCacheService(prefs: prefs);
      final savedAt = DateTime(2026, 5, 10, 14, 30);

      const reading = SensorReading(
        moisture: 52.3,
        ph: 6.8,
        temp: 23.1,
        humidity: 68.0,
        n: 90.0,
        p: 40.0,
        k: 160.0,
        battery: 4.1,
      );

      final didSave = await cache.saveSensorReading('soil-1', reading, timestamp: savedAt);
      expect(didSave, isTrue);

      // Re-instantiate service from persisted SharedPreferences to simulate restart.
      final reloadedCache = OfflineCacheService(prefs: prefs);
      final snapshot = await reloadedCache.readSensorReading('soil-1');

      expect(snapshot, isNotNull);
      expect(snapshot!.reading.moisture, 52.3);
      expect(snapshot.reading.ph, 6.8);
      expect(snapshot.reading.temp, 23.1);
      expect(snapshot.reading.humidity, 68.0);
      expect(snapshot.reading.n, 90.0);
      expect(snapshot.reading.p, 40.0);
      expect(snapshot.reading.k, 160.0);
      expect(snapshot.reading.battery, 4.1);
      expect(snapshot.updatedAt.toUtc(), savedAt.toUtc());
    });

    test('never overwrites valid cached reading with invalid or empty payload', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cache = OfflineCacheService(prefs: prefs);

      const valid = SensorReading(moisture: 44.0, ph: 6.5);
      await cache.saveSensorReading('soil-1', valid, timestamp: DateTime(2026, 5, 10, 10));

      final empty = SensorReading.fromJson({
        'moisture': double.nan,
        'ph': null,
        'temp': double.infinity,
      });
      expect(empty.hasAnyValidValue, isFalse);

      final overwritten = await cache.saveSensorReading('soil-1', empty);
      expect(overwritten, isFalse);

      final preserved = await cache.readSensorReading('soil-1');
      expect(preserved?.reading.moisture, 44.0);
      expect(preserved?.reading.ph, 6.5);
    });

    test('always marks cached RobotStatus as offline for safety', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final writer = OfflineCacheService(prefs: prefs);

      final liveStatus = RobotStatus(
        deviceId: 'rover-1',
        online: true,
        lastSeen: DateTime.now(),
        mode: RobotMode.auto,
        battery: 88,
      );
      await writer.saveRobotStatus('rover-1', liveStatus);

      final reader = OfflineCacheService(prefs: prefs);
      final cached = await reader.readRobotStatus('rover-1');
      expect(cached, isNotNull);
      expect(cached!.status.online, isFalse);
      expect(cached.status.isEffectiveOnline(), isFalse);
    });
  });

  group('LatestReadingNotifier offline fallback & reconnection', () {
    test('displays cached readings when offline and refreshes live when reconnected', () async {
      SharedPreferences.setMockInitialValues({});
      final fakeApi = _ToggleableApiClient();
      final container = ProviderContainer(
        overrides: [
          apiProvider.overrideWithValue(fakeApi),
        ],
      );
      addTearDown(container.dispose);

      // Keep provider alive during async operations.
      final sub = container.listen(latestProvider('soil-1'), (_, __) {});
      addTearDown(sub.close);

      await container.read(latestProvider('soil-1').notifier).refresh();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(latestProvider('soil-1')).valueOrNull?.moisture, 48.5);
      expect(container.read(deviceFreshnessProvider('soil-1')), DataFreshness.live);

      // Go offline and verify fallback returns valid cached data.
      fakeApi.shouldFail = true;
      await container.read(latestProvider('soil-1').notifier).refresh();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(latestProvider('soil-1')).valueOrNull?.moisture, 48.5);
      expect(container.read(deviceFreshnessProvider('soil-1')), DataFreshness.cached);
      expect(container.read(networkReachableProvider), isFalse);

      // Reconnect with new live sensor values.
      fakeApi.shouldFail = false;
      fakeApi.nextReading = const SensorReading(
        moisture: 55.0,
        ph: 6.7,
        temp: 25.0,
        humidity: 65.0,
      );
      await container.read(latestProvider('soil-1').notifier).refresh();
      await Future<void>.delayed(Duration.zero);

      expect(container.read(latestProvider('soil-1')).valueOrNull?.moisture, 55.0);
      expect(container.read(deviceFreshnessProvider('soil-1')), DataFreshness.live);
      expect(container.read(networkReachableProvider), isTrue);
    });
  });

  group('OfflineStatusBanner localization widget tests', () {
    testWidgets('shows localized offline banner and cached badge in all 3 languages', (tester) async {
      final lastUpdated = DateTime(2026, 5, 10, 9, 15);

      for (final entry in {
        'en': ('No internet connection. Showing last available readings.', 'Cached data'),
        'am': ('የኢንተርኔት ግንኙነት የለም። የመጨረሻው የተመዘገበ መረጃ እየታየ ነው።', 'የተቀመጠ መረጃ'),
        'om': ('Interneetiin hin jiru. Odeeffannoon dhumaa agarsiifamaa jira.', 'Odeeffannoo kuufame'),
      }.entries) {
        await tester.pumpWidget(
          MaterialApp(
            theme: lightTheme,
            locale: Locale(entry.key),
            supportedLocales: LocaleStorage.supportedLocales,
            localizationsDelegates: agriLocalizationsDelegates,
            home: Scaffold(
              body: Column(
                children: [
                  OfflineStatusBanner(lastUpdated: lastUpdated),
                  const CachedDataBadge(isCached: true),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(entry.value.$1), findsOneWidget);
        expect(find.text(entry.value.$2), findsOneWidget);
      }
    });
  });
}

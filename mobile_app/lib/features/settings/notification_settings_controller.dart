import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import 'models/notification_settings.dart';

final notificationSettingsControllerProvider = StateNotifierProvider<
    NotificationSettingsController, AsyncValue<NotificationSettings>>(
  (ref) => NotificationSettingsController(ref),
);

class NotificationSettingsController
    extends StateNotifier<AsyncValue<NotificationSettings>> {
  NotificationSettingsController(this._ref)
      : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    try {
      final settings = await _ref.read(apiProvider).notificationSettings();
      if (mounted) state = AsyncValue.data(settings);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> updateSettings(NotificationSettings updated) async {
    final previous = state.valueOrNull;
    state = AsyncValue.data(updated);
    try {
      final saved =
          await _ref.read(apiProvider).updateNotificationSettings(updated);
      if (mounted) state = AsyncValue.data(saved);
    } catch (_) {
      if (mounted && previous != null) {
        state = AsyncValue.data(previous);
      }
      rethrow;
    }
  }
}

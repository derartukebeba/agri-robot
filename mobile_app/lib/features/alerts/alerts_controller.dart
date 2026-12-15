import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/live/live_event.dart';
import '../../core/providers.dart';
import 'models/alert_item.dart';
import 'models/alert_rule.dart';

final alertsControllerProvider =
    StateNotifierProvider<AlertsController, AsyncValue<List<AlertItem>>>(
  (ref) => AlertsController(ref),
);

final unacknowledgedAlertCountProvider = Provider<int>((ref) {
  final alerts = ref.watch(alertsControllerProvider).valueOrNull ?? const [];
  return alerts.where((a) => !a.acknowledged).length;
});

final latestAlertProvider = Provider<AlertItem?>((ref) {
  final alerts = ref.watch(alertsControllerProvider).valueOrNull ?? const [];
  if (alerts.isEmpty) return null;
  return alerts.first;
});

final alertRulesControllerProvider =
    StateNotifierProvider<AlertRulesController, AsyncValue<List<AlertRule>>>(
  (ref) => AlertRulesController(ref),
);

class AlertsController extends StateNotifier<AsyncValue<List<AlertItem>>> {
  AlertsController(this._ref) : super(const AsyncValue.loading()) {
    _listenLive();
    refresh();
  }

  final Ref _ref;

  void _listenLive() {
    _ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final event = next.valueOrNull;
      if (event is AlertEvent) {
        prependLiveAlert(event.alert);
      }
    });
  }

  Future<void> refresh() async {
    try {
      final items = await _ref.read(apiProvider).alerts();
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      if (mounted) state = AsyncValue.data(items);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  void prependLiveAlert(AlertItem alert) {
    final current = state.valueOrNull ?? const <AlertItem>[];
    if (current.any((existing) => existing.id == alert.id)) return;
    state = AsyncValue.data([alert, ...current]);
  }

  Future<void> acknowledge(int alertId) async {
    final previous = state.valueOrNull;
    if (previous == null) return;

    state = AsyncValue.data([
      for (final item in previous)
        if (item.id == alertId) item.copyWith(acknowledged: true) else item,
    ]);

    try {
      await _ref.read(apiProvider).ackAlert(alertId);
    } catch (_) {
      if (mounted) state = AsyncValue.data(previous);
      rethrow;
    }
  }
}

class AlertRulesController extends StateNotifier<AsyncValue<List<AlertRule>>> {
  AlertRulesController(this._ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    try {
      final rules = await _ref.read(apiProvider).alertRules();
      if (mounted) state = AsyncValue.data(rules);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<void> toggleEnabled(AlertRule rule, bool enabled) async {
    final previous = state.valueOrNull;
    if (previous == null) return;

    state = AsyncValue.data([
      for (final item in previous)
        if (item.id == rule.id) item.copyWith(enabled: enabled) else item,
    ]);

    try {
      await _ref.read(apiProvider).updateAlertRule(rule.id, enabled: enabled);
    } catch (_) {
      if (mounted) state = AsyncValue.data(previous);
      rethrow;
    }
  }

  Future<void> createRule({
    required String deviceId,
    required String metric,
    required String operator,
    required double threshold,
  }) async {
    await _ref.read(apiProvider).createAlertRule(
          deviceId: deviceId,
          metric: metric,
          operator: operator,
          threshold: threshold,
        );
    await refresh();
  }

  Future<void> updateRule(int id, {double? threshold}) async {
    await _ref.read(apiProvider).updateAlertRule(id, threshold: threshold);
    await refresh();
  }

  Future<void> deleteRule(AlertRule rule) async {
    final previous = state.valueOrNull;
    if (previous == null) return;

    state = AsyncValue.data(previous.where((r) => r.id != rule.id).toList());

    try {
      await _ref.read(apiProvider).deleteAlertRule(rule.id);
    } catch (_) {
      if (mounted) state = AsyncValue.data(previous);
      rethrow;
    }
  }

  Future<void> restoreRule(AlertRule rule) async {
    final created = await _ref.read(apiProvider).createAlertRule(
          deviceId: rule.deviceId,
          metric: rule.metric,
          operator: rule.operator,
          threshold: rule.threshold,
        );
    if (!rule.enabled) {
      await _ref.read(apiProvider).updateAlertRule(created.id, enabled: false);
    }
    await refresh();
  }
}

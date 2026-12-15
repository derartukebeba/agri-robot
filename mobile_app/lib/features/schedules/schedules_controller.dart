import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers.dart';
import 'models/schedule_model.dart';

final schedulesControllerProvider = StateNotifierProvider<SchedulesController,
    AsyncValue<List<ScheduleModel>>>(
  (ref) => SchedulesController(ref),
);

class SchedulesController
    extends StateNotifier<AsyncValue<List<ScheduleModel>>> {
  SchedulesController(this._ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    if (!state.hasValue) {
      state = const AsyncValue.loading();
    }
    try {
      final list = await _ref.read(apiProvider).schedules();
      if (mounted) state = AsyncValue.data(list);
    } catch (e, st) {
      if (mounted) state = AsyncValue.error(e, st);
    }
  }

  Future<ScheduleModel> createSchedule({
    required String deviceId,
    required int missionId,
    required String name,
    required String repeat,
    required String startTimeUtc,
    List<int> weekdays = const [],
    String? startDateUtc,
  }) async {
    final created = await _ref.read(apiProvider).createSchedule(
          deviceId: deviceId,
          missionId: missionId,
          name: name,
          repeat: repeat,
          startTimeUtc: startTimeUtc,
          weekdays: weekdays,
          startDateUtc: startDateUtc,
        );
    final current = state.valueOrNull ?? const <ScheduleModel>[];
    state = AsyncValue.data([created, ...current]);
    return created;
  }

  Future<ScheduleModel> updateSchedule(
    int id, {
    bool? enabled,
    String? startTimeUtc,
    List<int>? weekdays,
    String? repeat,
    String? startDateUtc,
    String? name,
    String? deviceId,
    int? missionId,
  }) async {
    final prev = state.valueOrNull;
    if (prev != null && enabled != null) {
      state = AsyncValue.data([
        for (final s in prev)
          if (s.id == id)
            ScheduleModel(
              id: s.id,
              deviceId: name != null ? (deviceId ?? s.deviceId) : s.deviceId,
              missionId: missionId ?? s.missionId,
              name: name ?? s.name,
              repeat: repeat != null
                  ? ScheduleRepeat.fromApi(repeat)
                  : s.repeat,
              startTimeUtc: startTimeUtc ?? s.startTimeUtc,
              weekdays: weekdays ?? s.weekdays,
              startDateUtc: startDateUtc ?? s.startDateUtc,
              enabled: enabled,
              nextRunAtUtc: s.nextRunAtUtc,
              lastRunStatus: s.lastRunStatus,
            )
          else
            s,
      ]);
    }
    try {
      final updated = await _ref.read(apiProvider).updateSchedule(
            id,
            enabled: enabled,
            startTimeUtc: startTimeUtc,
            weekdays: weekdays,
            repeat: repeat,
            startDateUtc: startDateUtc,
            name: name,
            deviceId: deviceId,
            missionId: missionId,
          );
      final current = state.valueOrNull ?? const <ScheduleModel>[];
      state = AsyncValue.data([
        for (final s in current) s.id == id ? updated : s,
      ]);
      return updated;
    } catch (e) {
      if (prev != null && mounted) {
        state = AsyncValue.data(prev);
      }
      rethrow;
    }
  }

  Future<void> deleteSchedule(ScheduleModel schedule) async {
    final prev = state.valueOrNull ?? const <ScheduleModel>[];
    state = AsyncValue.data([
      for (final s in prev)
        if (s.id != schedule.id) s,
    ]);
    try {
      await _ref.read(apiProvider).deleteSchedule(schedule.id);
    } catch (e) {
      if (mounted) state = AsyncValue.data(prev);
      rethrow;
    }
  }

  /// Restores a recently deleted schedule (for the Undo SnackBar).
  Future<void> restoreSchedule(ScheduleModel schedule) async {
    final restored = await _ref.read(apiProvider).createSchedule(
          deviceId: schedule.deviceId,
          missionId: schedule.missionId,
          name: schedule.name,
          repeat: schedule.repeat.apiValue,
          startTimeUtc: schedule.startTimeUtc,
          weekdays: schedule.weekdays,
          startDateUtc: schedule.startDateUtc,
          enabled: schedule.enabled,
        );
    final current = state.valueOrNull ?? const <ScheduleModel>[];
    state = AsyncValue.data([restored, ...current]);
  }
}

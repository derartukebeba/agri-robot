import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/addis_time_utils.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../dashboard/models/device.dart';
import '../map/models/mission_model.dart';
import '../robot/models/robot_status.dart';
import 'models/schedule_model.dart';
import 'schedules_controller.dart';

class SchedulesScreen extends ConsumerWidget {
  const SchedulesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(schedulesControllerProvider);
    final devices = ref.watch(devicesProvider).valueOrNull ?? const <Device>[];
    final missions =
        ref.watch(missionsProvider).valueOrNull ?? const <MissionModel>[];
    final cs = Theme.of(context).colorScheme;

    final deviceNames = {for (final d in devices) d.deviceId: d.name};
    final missionNames = {for (final m in missions) m.id: m.name};

    return Scaffold(
      appBar: AppBar(
        title: const Text('Schedules'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/schedules/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add schedule'),
      ),
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(schedulesControllerProvider.notifier).refresh(),
        child: schedulesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(
            message: ApiException.friendlyMessage(e),
            onRetry: () =>
                ref.read(schedulesControllerProvider.notifier).refresh(),
          ),
          data: (list) {
            if (list.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 64),
                  EmptyState(
                    icon: Icons.schedule_outlined,
                    title: 'No schedules yet',
                    subtitle:
                        'Automate monitoring missions at recurring times.',
                    actionLabel: 'Add schedule',
                    onAction: () => context.push('/schedules/new'),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final s = list[index];
                final robotLabel = deviceNames[s.deviceId] ?? s.deviceId;
                final missionLabel =
                    missionNames[s.missionId] ?? 'Mission #${s.missionId}';
                final nextRun =
                    AddisTimeUtils.formatRelativeAddis(s.nextRunAtUtc);
                final robotStatus =
                    ref.watch(robotStatusProvider(s.deviceId)).valueOrNull;
                final manualBlocked = robotStatus?.mode == RobotMode.manual ||
                    robotStatus?.mode == RobotMode.paused;

                return Dismissible(
                  key: ValueKey('schedule-${s.id}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(
                      color: cs.error,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Icons.delete_outline, color: cs.onError),
                  ),
                  confirmDismiss: (_) async {
                    return await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Delete schedule?'),
                            content: Text('Delete "${s.name}"?'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(ctx).pop(false),
                                child: const Text('Cancel'),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.of(ctx).pop(true),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        ) ??
                        false;
                  },
                  onDismissed: (_) async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      await ref
                          .read(schedulesControllerProvider.notifier)
                          .deleteSchedule(s);
                      messenger
                        ..clearSnackBars()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('Deleted "${s.name}"'),
                            action: SnackBarAction(
                              label: 'Undo',
                              onPressed: () {
                                ref
                                    .read(schedulesControllerProvider.notifier)
                                    .restoreSchedule(s);
                              },
                            ),
                          ),
                        );
                    } catch (e) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(ApiException.friendlyMessage(e)),
                        ),
                      );
                    }
                  },
                  child: Card(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => context.push('/schedules/edit/${s.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Switch(
                                  value: s.enabled,
                                  onChanged: (val) async {
                                    try {
                                      await ref
                                          .read(schedulesControllerProvider
                                              .notifier)
                                          .updateSchedule(s.id, enabled: val);
                                    } catch (e) {
                                      if (!context.mounted) return;
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            ApiException.friendlyMessage(e),
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$robotLabel • $missionLabel',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            const SizedBox(height: 4),
                            Text(s.repeatSummary()),
                            if (manualBlocked) ...[
                              const SizedBox(height: 8),
                              Chip(
                                avatar: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: cs.warning,
                                ),
                                label: const Text(
                                  'Next run will be skipped while manual control is active',
                                ),
                                backgroundColor:
                                    cs.warning.withValues(alpha: 0.14),
                                labelStyle: TextStyle(
                                  color: cs.onSurface,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 16,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    'Next: $nextRun',
                                    style:
                                        Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                                if (s.lastRunStatus != null)
                                  _LastRunChip(status: s.lastRunStatus!),
                                const SizedBox(width: 6),
                                TextButton(
                                  onPressed: () =>
                                      context.push('/schedules/${s.id}/runs'),
                                  child: const Text('History'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _LastRunChip extends StatelessWidget {
  const _LastRunChip({required this.status});

  final ScheduleRunStatus status;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final color = switch (status) {
      ScheduleRunStatus.completed => cs.success,
      ScheduleRunStatus.started => cs.primary,
      ScheduleRunStatus.skipped => cs.warning,
      ScheduleRunStatus.failed => cs.error,
      ScheduleRunStatus.unknown => cs.onSurfaceVariant,
    };
    return Chip(
      label: Text(status.label),
      backgroundColor: color.withValues(alpha: 0.14),
      labelStyle: TextStyle(
        color: color,
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}

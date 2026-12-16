import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/addis_time_utils.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import '../robot/models/robot_status.dart';
import 'models/schedule_model.dart';
import 'run_reasons.dart';
import 'schedules_controller.dart';

class ScheduleDetailScreen extends ConsumerWidget {
  const ScheduleDetailScreen({
    super.key,
    required this.scheduleId,
  });

  final int scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(scheduleRunsProvider(scheduleId));
    final schedules =
        ref.watch(schedulesControllerProvider).valueOrNull ?? const [];
    final schedule =
        schedules.where((s) => s.id == scheduleId).firstOrNull;
    final robotStatus = schedule != null
        ? ref.watch(robotStatusProvider(schedule.deviceId)).valueOrNull
        : null;
    final manualBlocked = robotStatus?.mode == RobotMode.manual ||
        robotStatus?.mode == RobotMode.paused;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Run History'),
        actions: [
          IconButton(
            tooltip: 'Edit schedule',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/schedules/edit/$scheduleId'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(scheduleRunsProvider(scheduleId));
          await ref.read(scheduleRunsProvider(scheduleId).future);
        },
        child: runsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(
            message: 'Unable to load run history.',
            onRetry: () => ref.invalidate(scheduleRunsProvider(scheduleId)),
          ),
          data: (runs) {
            if (runs.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (manualBlocked) ...[
                    _ManualControlWarningChip(cs: cs),
                    const SizedBox(height: 16),
                  ],
                  const SizedBox(height: 48),
                  const EmptyState(
                    icon: Icons.event_note_outlined,
                    title: 'No runs yet',
                    subtitle: 'Scheduled executions and skip reasons appear here.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: runs.length + (manualBlocked ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                if (manualBlocked && index == 0) {
                  return _ManualControlWarningChip(cs: cs);
                }
                final run = runs[manualBlocked ? index - 1 : index];
                final localDt = AddisTimeUtils.toAddisWallClock(run.startedAt);
                final tsStr = DateFormat('MMM d, yyyy HH:mm').format(localDt);
                final color = _statusColor(run.status, cs);
                final formattedReason = ScheduleRunReasons.format(run.reason);

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: color.withValues(alpha: 0.14),
                      foregroundColor: color,
                      child: Icon(_statusIcon(run.status)),
                    ),
                    title: Text(run.status.label),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tsStr),
                        if (formattedReason.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              formattedReason,
                              style: TextStyle(color: color),
                            ),
                          ),
                      ],
                    ),
                    trailing: Chip(
                      label: Text(run.status.label),
                      backgroundColor: color.withValues(alpha: 0.14),
                      labelStyle: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w600,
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

  Color _statusColor(ScheduleRunStatus status, ColorScheme cs) {
    switch (status) {
      case ScheduleRunStatus.completed:
        return cs.success;
      case ScheduleRunStatus.started:
        return cs.primary;
      case ScheduleRunStatus.skipped:
        return cs.warning;
      case ScheduleRunStatus.failed:
        return cs.error;
      case ScheduleRunStatus.unknown:
        return cs.onSurfaceVariant;
    }
  }

  IconData _statusIcon(ScheduleRunStatus status) {
    switch (status) {
      case ScheduleRunStatus.completed:
        return Icons.check_circle_outline;
      case ScheduleRunStatus.started:
        return Icons.play_circle_outline;
      case ScheduleRunStatus.skipped:
        return Icons.skip_next_outlined;
      case ScheduleRunStatus.failed:
        return Icons.error_outline;
      case ScheduleRunStatus.unknown:
        return Icons.help_outline;
    }
  }
}

class _ManualControlWarningChip extends StatelessWidget {
  const _ManualControlWarningChip({required this.cs});

  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: Icon(Icons.warning_amber_rounded, size: 16, color: cs.warning),
      label: const Text(
        'Next run will be skipped while manual control is active',
      ),
      backgroundColor: cs.warning.withValues(alpha: 0.14),
      labelStyle: TextStyle(color: cs.onSurface, fontSize: 12),
    );
  }
}

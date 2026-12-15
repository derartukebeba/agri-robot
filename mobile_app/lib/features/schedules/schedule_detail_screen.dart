import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/addis_time_utils.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/error_state.dart';
import 'models/schedule_model.dart';

class ScheduleDetailScreen extends ConsumerWidget {
  const ScheduleDetailScreen({
    super.key,
    required this.scheduleId,
  });

  final int scheduleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runsAsync = ref.watch(scheduleRunsProvider(scheduleId));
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
                children: const [
                  SizedBox(height: 64),
                  EmptyState(
                    icon: Icons.event_note_outlined,
                    title: 'No runs yet',
                    subtitle: 'Scheduled executions and skip reasons appear here.',
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: runs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final run = runs[index];
                final localDt = AddisTimeUtils.toAddisWallClock(run.startedAt);
                final tsStr = DateFormat('MMM d, yyyy HH:mm').format(localDt);
                final color = _statusColor(run.status, cs);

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
                        if (run.reason != null && run.reason!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              run.reason!,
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

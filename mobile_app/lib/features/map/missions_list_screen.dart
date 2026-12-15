import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/robot_constants.dart';
import '../../core/geo/geo_utils.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import 'models/field_model.dart';
import 'models/mission_model.dart';

class MissionsListScreen extends ConsumerWidget {
  const MissionsListScreen({super.key});

  Future<void> _deleteMission(
    BuildContext context,
    WidgetRef ref,
    MissionModel mission,
  ) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete mission?'),
            content: Text('Delete "${mission.name}"?'),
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
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(apiProvider).deleteMission(mission.id);
      ref.invalidate(missionsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${mission.name}"')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.friendlyMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missionsAsync = ref.watch(missionsProvider);
    final fields = ref.watch(fieldsProvider).valueOrNull ?? const <FieldModel>[];
    final fieldNames = {for (final f in fields) f.id: f.name};
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Missions')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/missions/edit'),
        icon: const Icon(Icons.alt_route),
        label: const Text('Plan mission'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(missionsProvider);
          await ref.read(missionsProvider.future);
        },
        child: missionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(
            message: ApiException.friendlyMessage(e),
            onRetry: () => ref.invalidate(missionsProvider),
          ),
          data: (missions) {
            if (missions.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 64),
                  EmptyState(
                    icon: Icons.route_outlined,
                    title: 'No missions yet',
                    subtitle: 'Draw waypoints inside a field or generate scan rows.',
                    actionLabel: 'Plan mission',
                    onAction: () => context.push('/missions/edit'),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: missions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final m = missions[index];
                final meters = GeoUtils.polylineLengthMeters(m.waypoints);
                final eta = GeoUtils.estimateDuration(
                  m.waypoints,
                  speedMetersPerSecond: RobotConstants.defaultSpeedMetersPerSecond,
                );
                final fieldLabel = fieldNames[m.fieldId] ?? 'Field #${m.fieldId}';

                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.secondary,
                      foregroundColor: cs.primary,
                      child: const Icon(Icons.route_outlined),
                    ),
                    title: Text(m.name),
                    subtitle: Text(
                      '$fieldLabel • ${m.taskType.label} • '
                      '${m.waypoints.length} pts • '
                      '${meters.toStringAsFixed(0)} m (~${eta.inMinutes} min)',
                    ),
                    onTap: () => context.push('/missions/edit/${m.id}'),
                    trailing: IconButton(
                      tooltip: 'Delete mission',
                      icon: Icon(Icons.delete_outline, color: cs.error),
                      onPressed: () => _deleteMission(context, ref, m),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/section_header.dart';
import '../dashboard/models/device.dart';
import '../map/models/field_model.dart';
import '../map/models/mission_model.dart';
import 'models/robot_command.dart';
import 'models/robot_status.dart';
import 'robot_controller.dart';
import 'widgets/command_history_list.dart';
import 'widgets/control_buttons.dart';
import 'widgets/emergency_stop_button.dart';
import 'widgets/go_to_location_card.dart';
import 'widgets/manual_drive_pad.dart';
import 'widgets/robot_status_card.dart';

class RobotControlScreen extends ConsumerWidget {
  const RobotControlScreen({
    super.key,
    required this.deviceId,
  });

  final String deviceId;

  String _robotName(List<Device>? devices) {
    if (devices == null) return deviceId;
    for (final d in devices) {
      if (d.deviceId == deviceId) return d.name;
    }
    return deviceId;
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(robotStatusProvider(deviceId));
    ref.invalidate(commandHistoryProvider(deviceId));
  }

  Future<bool> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _runGuardedCommand(
    BuildContext context,
    WidgetRef ref,
    Future<CommandOutcome?> Function() action, {
    bool skipOfflineCheck = false,
  }) async {
    final latestStatus = ref.read(robotStatusProvider(deviceId)).valueOrNull;
    if (!skipOfflineCheck && (latestStatus == null || !latestStatus.isEffectiveOnline())) {
      _showSnackBar(
        context,
        'Robot is offline. Command was not sent.',
        isError: true,
      );
      return;
    }

    try {
      final outcome = await action();
      if (!context.mounted || outcome == null) return;
      final isError = outcome.status == CommandStatus.failed ||
          outcome.status == CommandStatus.timeout;
      _showSnackBar(context, outcome.message, isError: isError);
    } on ApiException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!context.mounted) return;
      _showSnackBar(context, 'Could not send command.', isError: true);
    }
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
  }) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? colors.error : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(robotStatusProvider(deviceId));
    final historyAsync = ref.watch(commandHistoryProvider(deviceId));
    final controlState = ref.watch(robotControllerProvider(deviceId));
    final devices = ref.watch(devicesProvider).valueOrNull;
    final robotName = _robotName(devices);

    final status = statusAsync.valueOrNull;
    final effectiveOnline = status != null && status.isEffectiveOnline();

    return Scaffold(
      appBar: AppBar(title: Text(robotName)),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: EmergencyStopButton(
            enabled: effectiveOnline,
            sending: controlState.emergencySending,
            onTriggered: () => _runGuardedCommand(
              context,
              ref,
              () => ref.read(robotControllerProvider(deviceId).notifier).emergencyStop(),
            ),
          ),
        ),
      ),
      body: statusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message: e is ApiException ? e.message : 'Unable to load robot status.',
          onRetry: () => _refresh(ref),
        ),
        data: (currentStatus) {
          final isOnline = currentStatus.isEffectiveOnline();
          final offlineReason = !currentStatus.online
              ? 'Robot is currently offline. Controls are disabled until it reconnects.'
              : 'Status is older than 60 seconds. Treating robot as offline for safety.';

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                RobotStatusCard(
                  robotName: robotName,
                  status: currentStatus,
                  effectiveOnline: isOnline,
                ),
                if (!isOnline) ...[
                  const SizedBox(height: 12),
                  _OfflineBanner(reason: offlineReason),
                ],
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Operating mode',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<RobotMode>(
                            emptySelectionAllowed: true,
                            segments: const [
                              ButtonSegment(
                                value: RobotMode.auto,
                                label: Text('Auto'),
                                icon: Icon(Icons.auto_mode_outlined),
                              ),
                              ButtonSegment(
                                value: RobotMode.manual,
                                label: Text('Manual'),
                                icon: Icon(Icons.gamepad_outlined),
                              ),
                            ],
                            selected: {
                              if (currentStatus.mode == RobotMode.auto ||
                                  currentStatus.mode == RobotMode.manual)
                                currentStatus.mode,
                            },
                            onSelectionChanged: (!isOnline || controlState.isBusy)
                                ? null
                                : (selection) async {
                                    if (selection.isEmpty) return;
                                    final nextMode = selection.first;
                                    if (nextMode == currentStatus.mode) return;
                                    final ok = await _confirmAction(
                                      context,
                                      title: 'Switch to ${nextMode.label} mode?',
                                      message:
                                          'The robot will switch from ${currentStatus.mode.label} to ${nextMode.label} mode.',
                                      confirmLabel: 'Switch mode',
                                    );
                                    if (!ok || !context.mounted) return;
                                    await _runGuardedCommand(
                                      context,
                                      ref,
                                      () => ref
                                          .read(robotControllerProvider(deviceId).notifier)
                                          .setMode(nextMode),
                                    );
                                  },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ControlButtons(
                  online: isOnline,
                  isRunning: currentStatus.isRunning,
                  isIdle: currentStatus.isIdle,
                  activeAction: controlState.activeAction,
                  onStart: () async {
                    final ok = await _confirmAction(
                      context,
                      title: 'Start robot?',
                      message: 'Start autonomous operation on $robotName.',
                      confirmLabel: 'Start',
                    );
                    if (!ok || !context.mounted) return;
                    await _runGuardedCommand(
                      context,
                      ref,
                      () => ref.read(robotControllerProvider(deviceId).notifier).start(),
                    );
                  },
                  onStop: () async {
                    final ok = await _confirmAction(
                      context,
                      title: 'Stop robot?',
                      message: 'Stop $robotName and pause its current task.',
                      confirmLabel: 'Stop',
                    );
                    if (!ok || !context.mounted) return;
                    await _runGuardedCommand(
                      context,
                      ref,
                      () => ref.read(robotControllerProvider(deviceId).notifier).stop(),
                    );
                  },
                ),
                if (kEnableManualDrive && currentStatus.mode == RobotMode.manual) ...[
                  const SizedBox(height: 16),
                  ManualDrivePad(
                    enabled: isOnline && !controlState.isBusy,
                    onMoveStart: (dir) => ref
                        .read(robotControllerProvider(deviceId).notifier)
                        .sendManualMove(dir),
                    onMoveStop: () => ref
                        .read(robotControllerProvider(deviceId).notifier)
                        .sendManualStop(),
                  ),
                ],
                const SizedBox(height: 16),
                GoToLocationCard(
                  enabled: isOnline && !controlState.isBusy,
                  loading: controlState.activeAction == 'goto',
                  robotLat: currentStatus.lat,
                  robotLon: currentStatus.lon,
                  fields: ref.watch(fieldsProvider).valueOrNull ?? const <FieldModel>[],
                  onSend: (lat, lon, safetyWarning) async {
                    final warningLine =
                        safetyWarning != null ? '\n\nWarning: $safetyWarning' : '';
                    final ok = await _confirmAction(
                      context,
                      title: 'Send robot here?',
                      message:
                          'Navigate $robotName to (${lat.toStringAsFixed(4)}, ${lon.toStringAsFixed(4)}).$warningLine',
                      confirmLabel: 'Send',
                    );
                    if (!ok || !context.mounted) return;
                    await _runGuardedCommand(
                      context,
                      ref,
                      () => ref
                          .read(robotControllerProvider(deviceId).notifier)
                          .goTo(lat, lon),
                    );
                  },
                ),
                const SizedBox(height: 16),
                _RunMissionCard(
                  enabled: isOnline && !controlState.isBusy,
                  loading: controlState.activeAction == 'run_mission',
                  onRunMission: (mission) async {
                    final ok = await _confirmAction(
                      context,
                      title: 'Run mission?',
                      message:
                          'Run "${mission.name}" (${mission.waypoints.length} waypoints) on $robotName.',
                      confirmLabel: 'Run',
                    );
                    if (!ok || !context.mounted) return;
                    await _runGuardedCommand(
                      context,
                      ref,
                      () => ref
                          .read(robotControllerProvider(deviceId).notifier)
                          .runMission(
                            missionId: mission.id,
                            waypoints: mission.waypoints,
                          ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                const SectionHeader(title: 'Command history'),
                historyAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => ErrorState(
                    message: e is ApiException
                        ? e.message
                        : 'Unable to load command history.',
                    onRetry: () => ref.invalidate(commandHistoryProvider(deviceId)),
                  ),
                  data: (commands) => CommandHistoryList(
                    commands: commands,
                    timedOutCmdIds: controlState.timedOutCmdIds,
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.reason});

  final String reason;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.error.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.wifi_off_rounded, color: colors.error),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Robot is offline',
                  style: textTheme.titleMedium?.copyWith(color: colors.error),
                ),
                const SizedBox(height: 2),
                Text(reason, style: textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RunMissionCard extends ConsumerStatefulWidget {
  const _RunMissionCard({
    required this.enabled,
    required this.loading,
    required this.onRunMission,
  });

  final bool enabled;
  final bool loading;
  final Future<void> Function(MissionModel mission) onRunMission;

  @override
  ConsumerState<_RunMissionCard> createState() => _RunMissionCardState();
}

class _RunMissionCardState extends ConsumerState<_RunMissionCard> {
  int? _selectedMissionId;

  @override
  Widget build(BuildContext context) {
    final missionsAsync = ref.watch(missionsProvider);
    final missions = missionsAsync.valueOrNull ?? const <MissionModel>[];
    if (_selectedMissionId == null && missions.isNotEmpty) {
      _selectedMissionId = missions.first.id;
    }
    final selected =
        missions.where((m) => m.id == _selectedMissionId).firstOrNull;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Run mission',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (missionsAsync.isLoading && missions.isEmpty)
              const LinearProgressIndicator()
            else if (missions.isEmpty)
              const Text('No saved missions yet. Plan one from the Map tab.')
            else ...[
              DropdownButtonFormField<int>(
                initialValue:
                    missions.any((m) => m.id == _selectedMissionId)
                        ? _selectedMissionId
                        : null,
                decoration: const InputDecoration(
                  labelText: 'Saved mission',
                  prefixIcon: Icon(Icons.route_outlined),
                ),
                items: [
                  for (final m in missions)
                    DropdownMenuItem(
                      value: m.id,
                      child: Text('${m.name} (${m.waypoints.length} pts)'),
                    ),
                ],
                onChanged: widget.enabled && !widget.loading
                    ? (val) => setState(() => _selectedMissionId = val)
                    : null,
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: widget.enabled &&
                          !widget.loading &&
                          selected != null
                      ? () => widget.onRunMission(selected)
                      : null,
                  icon: widget.loading
                      ? SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Theme.of(context).colorScheme.onPrimary,
                          ),
                        )
                      : const Icon(Icons.play_arrow_outlined),
                  label: const Text('Run mission'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/section_header.dart';
import '../dashboard/models/device.dart';
import '../map/models/field_model.dart';
import '../map/models/mission_model.dart';
import 'drive_controller.dart';
import 'models/robot_capabilities.dart';
import 'models/robot_command.dart';
import 'models/robot_control_policy.dart';
import 'models/robot_status.dart';
import 'robot_controller.dart';
import 'widgets/command_history_list.dart';
import 'widgets/emergency_stop_button.dart';
import 'widgets/go_to_location_card.dart';
import 'widgets/manual_drive_pad.dart';
import 'widgets/robot_status_card.dart';

class RobotControlScreen extends ConsumerStatefulWidget {
  const RobotControlScreen({
    super.key,
    required this.deviceId,
  });

  final String deviceId;

  @override
  ConsumerState<RobotControlScreen> createState() => _RobotControlScreenState();
}

class _RobotControlScreenState extends ConsumerState<RobotControlScreen>
    with WidgetsBindingObserver {
  bool _manualWakeActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      ref.read(driveControllerProvider(widget.deviceId).notifier).onAppPaused();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _setDrivingScreenLock(false);
    super.dispose();
  }

  Future<void> _setDrivingScreenLock(bool active) async {
    if (_manualWakeActive == active) return;
    _manualWakeActive = active;
    try {
      if (active) {
        await WakelockPlus.enable();
        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);
      } else {
        await WakelockPlus.disable();
        await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      }
    } catch (_) {}
  }

  String _robotName(List<Device>? devices) {
    if (devices == null) return widget.deviceId;
    for (final d in devices) {
      if (d.deviceId == widget.deviceId) return d.name;
    }
    return widget.deviceId;
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(robotStatusProvider(widget.deviceId));
    ref.invalidate(commandHistoryProvider(widget.deviceId));
    ref.invalidate(robotCapabilitiesProvider(widget.deviceId));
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
    Future<CommandOutcome?> Function() action, {
    bool skipOfflineCheck = false,
  }) async {
    final latestStatus =
        ref.read(robotStatusProvider(widget.deviceId)).valueOrNull;
    if (!skipOfflineCheck &&
        (latestStatus == null || !latestStatus.isEffectiveOnline())) {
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

  Future<void> _handleTakeManualControl(
    BuildContext context,
    RobotStatus currentStatus,
    String robotName,
  ) async {
    final isRunningAuto = currentStatus.mode == RobotMode.auto;
    final confirmed = await _confirmAction(
      context,
      title: 'Take manual control?',
      message: isRunningAuto
          ? 'The running mission on $robotName will PAUSE, and the robot will stop immediately if connection is lost.'
          : 'You will lock exclusive manual control of $robotName. The robot stops immediately if connection is lost.',
      confirmLabel: 'Take control',
    );
    if (!confirmed || !context.mounted) return;

    final robotNotifier =
        ref.read(robotControllerProvider(widget.deviceId).notifier);
    final driveNotifier =
        ref.read(driveControllerProvider(widget.deviceId).notifier);

    final ok = await driveNotifier.takeManualControl(
      currentMode: currentStatus.mode,
      sendPause: () async {
        final res = await robotNotifier.pause();
        if (res == null || res.status == CommandStatus.failed || res.status == CommandStatus.timeout) {
          throw ApiException(res?.message ?? 'Could not pause robot.');
        }
      },
      sendManualMode: () async {
        final res = await robotNotifier.setMode(RobotMode.manual);
        if (res == null || res.status == CommandStatus.failed || res.status == CommandStatus.timeout) {
          throw ApiException(res?.message ?? 'Could not switch to manual mode.');
        }
      },
    );

    if (!context.mounted) return;
    if (ok) {
      _showSnackBar(context, 'Manual control active on $robotName.');
    } else {
      final err = ref.read(driveControllerProvider(widget.deviceId)).errorBanner;
      if (err != null) {
        _showSnackBar(context, err, isError: true);
      }
    }
  }

  Future<void> _handleGiveBackControl(
    BuildContext context,
    String robotName,
  ) async {
    final driveNotifier =
        ref.read(driveControllerProvider(widget.deviceId).notifier);
    final robotNotifier =
        ref.read(robotControllerProvider(widget.deviceId).notifier);

    final wasPaused = await driveNotifier.giveBackControl();
    if (!context.mounted) return;

    if (!wasPaused) {
      await _runGuardedCommand(
        context,
        () => robotNotifier.setMode(RobotMode.idle),
      );
      return;
    }

    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Give back control'),
        content: Text(
          'The previous mission on $robotName was paused when you took manual control.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'idle'),
            child: const Text('Stay idle'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'resume'),
            child: const Text('Resume mission'),
          ),
        ],
      ),
    );
    if (!context.mounted) return;
    if (choice == 'resume') {
      await _runGuardedCommand(context, () => robotNotifier.resume());
    } else {
      await _runGuardedCommand(
        context,
        () => robotNotifier.setMode(RobotMode.idle),
      );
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
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(robotStatusProvider(widget.deviceId));
    final historyAsync = ref.watch(commandHistoryProvider(widget.deviceId));
    final controlState = ref.watch(robotControllerProvider(widget.deviceId));
    final driveState = ref.watch(driveControllerProvider(widget.deviceId));
    final capabilities = ref
            .watch(robotCapabilitiesProvider(widget.deviceId))
            .valueOrNull ??
        const RobotCapabilities();
    final devices = ref.watch(devicesProvider).valueOrNull;
    final robotName = _robotName(devices);

    _setDrivingScreenLock(driveState.hasLease);

    final status = statusAsync.valueOrNull;
    final effectiveOnline = status != null && status.isEffectiveOnline();
    final cs = Theme.of(context).colorScheme;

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
              () => ref
                  .read(robotControllerProvider(widget.deviceId).notifier)
                  .emergencyStop(),
            ),
          ),
        ),
      ),
      body: statusAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message:
              e is ApiException ? e.message : 'Unable to load robot status.',
          onRetry: () => _refresh(ref),
        ),
        data: (currentStatus) {
          final isOnline = currentStatus.isEffectiveOnline();
          final offlineReason = !currentStatus.online
              ? 'Robot is currently offline. Controls are disabled until it reconnects.'
              : 'Status is older than 60 seconds. Treating robot as offline for safety.';

          Device? thisDevice;
          if (devices != null) {
            for (final d in devices) {
              if (d.deviceId == widget.deviceId) {
                thisDevice = d;
                break;
              }
            }
          }

          final manualDriveEnabled = currentStatus.manualDrive ||
              capabilities.manualDrive ||
              (thisDevice?.manualDrive ?? false);

          final allowed = allowedControlsForMode(
            currentStatus.mode,
            manualDriveEnabled: manualDriveEnabled,
          );
          final busy = controlState.isBusy ||
              driveState.acquiring ||
              driveState.releasing;

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (driveState.hasLease && driveState.acquiredAt != null) ...[
                  _ManualControlBanner(
                    acquiredAt: driveState.acquiredAt!,
                    speedLabel: driveState.speedPreset.label,
                  ),
                  const SizedBox(height: 12),
                ],
                if (driveState.errorBanner != null) ...[
                  _AlertStrip(
                    icon: Icons.gpp_maybe_outlined,
                    message: driveState.errorBanner!,
                    color: cs.error,
                  ),
                  const SizedBox(height: 12),
                ],
                RobotStatusCard(
                  robotName: robotName,
                  status: currentStatus,
                  effectiveOnline: isOnline,
                ),
                if (!isOnline) ...[
                  const SizedBox(height: 12),
                  _OfflineBanner(reason: offlineReason),
                ],
                if (currentStatus.mode == RobotMode.error) ...[
                  const SizedBox(height: 16),
                  _ErrorRecoveryCard(
                    errorText: currentStatus.errorMessage ??
                        'Robot entered an error state and stopped.',
                    enabled: isOnline && !busy,
                    loading: controlState.activeAction == 'set_mode',
                    onClearError: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Clear robot error?',
                        message:
                            'Reset $robotName back to Idle mode after checking the robot safely.',
                        confirmLabel: 'Clear error',
                      );
                      if (!ok || !context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .clearError(),
                      );
                    },
                  ),
                ],
                if (allowed.contains(RobotControlAction.modeSelector)) ...[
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
                              onSelectionChanged: (!isOnline || busy)
                                  ? null
                                  : (selection) async {
                                      if (selection.isEmpty) return;
                                      final nextMode = selection.first;
                                      if (nextMode == currentStatus.mode) return;
                                      if (nextMode == RobotMode.manual) {
                                        await _handleTakeManualControl(
                                          context,
                                          currentStatus,
                                          robotName,
                                        );
                                        return;
                                      }
                                      final ok = await _confirmAction(
                                        context,
                                        title:
                                            'Switch to ${nextMode.label} mode?',
                                        message:
                                            'The robot will switch from ${currentStatus.mode.label} to ${nextMode.label} mode.',
                                        confirmLabel: 'Switch mode',
                                      );
                                      if (!ok || !context.mounted) return;
                                      await _runGuardedCommand(
                                        context,
                                        () => ref
                                            .read(robotControllerProvider(
                                                    widget.deviceId)
                                                .notifier)
                                            .setMode(nextMode),
                                      );
                                    },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (allowed.contains(RobotControlAction.start) ||
                    allowed.contains(RobotControlAction.pause) ||
                    allowed.contains(RobotControlAction.resume) ||
                    allowed.contains(RobotControlAction.stop) ||
                    allowed.contains(RobotControlAction.returnToBase) ||
                    allowed.contains(RobotControlAction.takeManualControl) ||
                    allowed.contains(RobotControlAction.giveBackControl)) ...[
                  const SizedBox(height: 16),
                  _ModeActionPanel(
                    allowed: allowed,
                    online: isOnline,
                    busy: busy,
                    activeAction: controlState.activeAction,
                    acquiringLease: driveState.acquiring,
                    releasingLease: driveState.releasing,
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
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .start(),
                      );
                    },
                    onPause: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Pause robot?',
                        message: 'Pause current operation on $robotName.',
                        confirmLabel: 'Pause',
                      );
                      if (!ok || !context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .pause(),
                      );
                    },
                    onResume: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Resume robot?',
                        message: 'Resume paused mission on $robotName.',
                        confirmLabel: 'Resume',
                      );
                      if (!ok || !context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .resume(),
                      );
                    },
                    onStop: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Stop robot?',
                        message: 'Stop $robotName and end its current task.',
                        confirmLabel: 'Stop',
                      );
                      if (!ok || !context.mounted) return;
                      if (driveState.hasLease) {
                        await ref
                            .read(driveControllerProvider(widget.deviceId)
                                .notifier)
                            .giveBackControl();
                      }
                      if (!context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .stop(),
                      );
                    },
                    onReturnToBase: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Return to base?',
                        message: 'Send $robotName back to its saved base station.',
                        confirmLabel: 'Return to base',
                      );
                      if (!ok || !context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .returnToBase(),
                      );
                    },
                    onTakeManual: () => _handleTakeManualControl(
                      context,
                      currentStatus,
                      robotName,
                    ),
                    onGiveBackControl: () =>
                        _handleGiveBackControl(context, robotName),
                  ),
                ],
                if (allowed.contains(RobotControlAction.manualDrivePad)) ...[
                  const SizedBox(height: 16),
                  if (!driveState.hasLease)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Acquire drive lease to steer manually.',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: (!isOnline || busy)
                                  ? null
                                  : () => _handleTakeManualControl(
                                        context,
                                        currentStatus,
                                        robotName,
                                      ),
                              icon: const Icon(Icons.gamepad_outlined),
                              label: const Text('Take manual control'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ManualDrivePad(
                      enabled: isOnline && !driveState.driveDisabledByLatency,
                      speedPreset: driveState.speedPreset,
                      onSpeedChanged: (preset) => ref
                          .read(driveControllerProvider(widget.deviceId)
                              .notifier)
                          .setSpeedPreset(preset),
                      onDrive: (vx, wz) => ref
                          .read(driveControllerProvider(widget.deviceId)
                              .notifier)
                          .startOrUpdateDrive(vx, wz),
                      onRelease: () => ref
                          .read(driveControllerProvider(widget.deviceId)
                              .notifier)
                          .releaseInput(),
                      latencyMs: driveState.lastLatencyMs,
                      warningMessage: driveState.connectionWarning,
                    ),
                ],
                if (allowed.contains(RobotControlAction.goTo)) ...[
                  const SizedBox(height: 16),
                  GoToLocationCard(
                    enabled: isOnline && !busy,
                    loading: controlState.activeAction == 'goto',
                    robotLat: currentStatus.lat,
                    robotLon: currentStatus.lon,
                    baseLat: currentStatus.baseLat ?? thisDevice?.baseLat,
                    baseLon: currentStatus.baseLon ?? thisDevice?.baseLon,
                    fields: ref.watch(fieldsProvider).valueOrNull ??
                        const <FieldModel>[],
                    onReturnToBase: () async {
                      final ok = await _confirmAction(
                        context,
                        title: 'Return to base?',
                        message:
                            'Send $robotName back to its saved base station.',
                        confirmLabel: 'Return to base',
                      );
                      if (!ok || !context.mounted) return;
                      await _runGuardedCommand(
                        context,
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .returnToBase(),
                      );
                    },
                    onSend: (lat, lon, safetyWarning) async {
                      final warningLine = safetyWarning != null
                          ? '\n\nWarning: $safetyWarning'
                          : '';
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
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .goTo(lat, lon),
                      );
                    },
                  ),
                ],
                if (allowed.contains(RobotControlAction.runMission)) ...[
                  const SizedBox(height: 16),
                  _RunMissionCard(
                    enabled: isOnline && !busy,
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
                        () => ref
                            .read(robotControllerProvider(widget.deviceId)
                                .notifier)
                            .runMission(
                              missionId: mission.id,
                              waypoints: mission.waypoints,
                            ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
                const SectionHeader(title: 'Command history'),
                historyAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => ErrorState(
                    message: e is ApiException
                        ? e.message
                        : 'Unable to load command history.',
                    onRetry: () =>
                        ref.invalidate(commandHistoryProvider(widget.deviceId)),
                  ),
                  data: (commands) => CommandHistoryList(
                    commands: commands,
                    timedOutCmdIds: controlState.timedOutCmdIds,
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ManualControlBanner extends StatefulWidget {
  const _ManualControlBanner({
    required this.acquiredAt,
    required this.speedLabel,
  });

  final DateTime acquiredAt;
  final String speedLabel;

  @override
  State<_ManualControlBanner> createState() => _ManualControlBannerState();
}

class _ManualControlBannerState extends State<_ManualControlBanner> {
  Timer? _timer;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _elapsed = DateTime.now().difference(widget.acquiredAt);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsed = DateTime.now().difference(widget.acquiredAt);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final mins = _elapsed.inMinutes.toString().padLeft(2, '0');
    final secs = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.warning.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.warning),
      ),
      child: Row(
        children: [
          Icon(Icons.gamepad, color: cs.onSurface),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'MANUAL CONTROL (${widget.speedLabel})',
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          Text(
            '$mins:$secs',
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _AlertStrip extends StatelessWidget {
  const _AlertStrip({
    required this.icon,
    required this.message,
    required this.color,
  });

  final IconData icon;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorRecoveryCard extends StatelessWidget {
  const _ErrorRecoveryCard({
    required this.errorText,
    required this.enabled,
    required this.loading,
    required this.onClearError,
  });

  final String errorText;
  final bool enabled;
  final bool loading;
  final VoidCallback onClearError;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.error_outline, color: cs.error),
                const SizedBox(width: 8),
                Text(
                  'Robot Error',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(color: cs.error),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(errorText),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: enabled && !loading ? onClearError : null,
                icon: loading
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.onPrimary,
                        ),
                      )
                    : const Icon(Icons.refresh),
                label: const Text('Clear error'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeActionPanel extends StatelessWidget {
  const _ModeActionPanel({
    required this.allowed,
    required this.online,
    required this.busy,
    required this.activeAction,
    required this.acquiringLease,
    required this.releasingLease,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onStop,
    required this.onReturnToBase,
    required this.onTakeManual,
    required this.onGiveBackControl,
  });

  final Set<RobotControlAction> allowed;
  final bool online;
  final bool busy;
  final String? activeAction;
  final bool acquiringLease;
  final bool releasingLease;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;
  final VoidCallback onReturnToBase;
  final VoidCallback onTakeManual;
  final VoidCallback onGiveBackControl;

  @override
  Widget build(BuildContext context) {
    final canAct = online && !busy;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (allowed.contains(RobotControlAction.start))
              FilledButton.icon(
                onPressed: canAct ? onStart : null,
                icon: activeAction == 'start'
                    ? _spinner(context, filled: true)
                    : const Icon(Icons.play_arrow),
                label: const Text('Start'),
              ),
            if (allowed.contains(RobotControlAction.pause))
              FilledButton.icon(
                onPressed: canAct ? onPause : null,
                icon: activeAction == 'pause'
                    ? _spinner(context, filled: true)
                    : const Icon(Icons.pause),
                label: const Text('Pause'),
              ),
            if (allowed.contains(RobotControlAction.resume))
              FilledButton.icon(
                onPressed: canAct ? onResume : null,
                icon: activeAction == 'resume'
                    ? _spinner(context, filled: true)
                    : const Icon(Icons.play_arrow),
                label: const Text('Resume'),
              ),
            if (allowed.contains(RobotControlAction.stop)) ...[
              if (allowed.contains(RobotControlAction.start) ||
                  allowed.contains(RobotControlAction.pause) ||
                  allowed.contains(RobotControlAction.resume))
                const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: canAct ? onStop : null,
                icon: activeAction == 'stop'
                    ? _spinner(context, filled: false)
                    : const Icon(Icons.stop),
                label: const Text('Stop'),
              ),
            ],
            if (allowed.contains(RobotControlAction.returnToBase)) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: canAct ? onReturnToBase : null,
                icon: activeAction == 'return_to_base'
                    ? _spinner(context, filled: false)
                    : const Icon(Icons.home_outlined),
                label: const Text('Return to base'),
              ),
            ],
            if (allowed.contains(RobotControlAction.takeManualControl)) ...[
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: canAct ? onTakeManual : null,
                icon: acquiringLease
                    ? _spinner(context, filled: false)
                    : const Icon(Icons.gamepad_outlined),
                label: const Text('Take manual control'),
              ),
            ],
            if (allowed.contains(RobotControlAction.giveBackControl)) ...[
              const SizedBox(height: 10),
              FilledButton.icon(
                onPressed: canAct ? onGiveBackControl : null,
                icon: releasingLease
                    ? _spinner(context, filled: true)
                    : const Icon(Icons.assignment_return_outlined),
                label: const Text('Give back control'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _spinner(BuildContext context, {required bool filled}) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      width: 18,
      height: 18,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: filled ? cs.onPrimary : cs.primary,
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
        color: colors.error.withValues(alpha: 0.08),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/responsive_web_shell.dart';
import '../../core/widgets/section_header.dart';
import '../dashboard/models/device.dart';
import '../dashboard/widgets/offline_status_banner.dart';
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

  String _localizedOutcomeMessage(BuildContext context, CommandOutcome outcome) {
    final l10n = context.l10n;
    final actionLabel = l10n.commandActionLabel(outcome.action);
    switch (outcome.status) {
      case CommandStatus.accepted:
        return l10n.cmdOutcomeAccepted(actionLabel);
      case CommandStatus.done:
        return l10n.cmdOutcomeDone(actionLabel);
      case CommandStatus.failed:
        return l10n.cmdOutcomeFailed(actionLabel);
      case CommandStatus.timeout:
        return l10n.robotDidNotRespond;
      case CommandStatus.sent:
      case CommandStatus.unknown:
        return l10n.cmdOutcomeSent(actionLabel);
    }
  }

  Future<bool> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final l10n = context.l10n;
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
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
    final l10n = context.l10n;
    final isOffline = ref.read(isOfflineProvider);
    final latestStatus = ref.read(robotStatusProvider(deviceId)).valueOrNull;
    if (!skipOfflineCheck &&
        (isOffline || latestStatus == null || !latestStatus.isEffectiveOnline())) {
      _showSnackBar(
        context,
        l10n.robotOfflineCommandBlocked,
        isError: true,
      );
      return;
    }

    try {
      final outcome = await action();
      if (!context.mounted || outcome == null) return;
      final isError = outcome.status == CommandStatus.failed ||
          outcome.status == CommandStatus.timeout;
      _showSnackBar(
        context,
        _localizedOutcomeMessage(context, outcome),
        isError: isError,
      );
    } on ApiException catch (e) {
      if (!context.mounted) return;
      _showSnackBar(context, e.message, isError: true);
    } catch (_) {
      if (!context.mounted) return;
      _showSnackBar(context, l10n.robotCommandSendError, isError: true);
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
    final l10n = context.l10n;
    final statusAsync = ref.watch(robotStatusProvider(deviceId));
    final historyAsync = ref.watch(commandHistoryProvider(deviceId));
    final controlState = ref.watch(robotControllerProvider(deviceId));
    final devices = ref.watch(devicesProvider).valueOrNull;
    final isOffline = ref.watch(isOfflineProvider);
    final freshness = ref.watch(deviceFreshnessProvider(deviceId));
    final lastUpdated = ref.watch(deviceLastUpdatedProvider(deviceId));
    final robotName = _robotName(devices);

    final status = statusAsync.valueOrNull;
    final effectiveOnline = !isOffline && status != null && status.isEffectiveOnline();
    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell ? null : AppBar(title: Text(robotName)),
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
          message: e is ApiException ? e.message : l10n.robotLoadStatusError,
          onRetry: () => _refresh(ref),
        ),
        data: (currentStatus) {
          final isOnline = !isOffline && currentStatus.isEffectiveOnline();
          final offlineReason = isOffline
              ? l10n.offlineRobotControlWarning
              : !currentStatus.online
                  ? l10n.robotOfflineReasonDisconnected
                  : l10n.robotOfflineReasonStale;

          return RefreshIndicator(
            onRefresh: () => _refresh(ref),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (isOffline || freshness == DataFreshness.cached) ...[
                  OfflineStatusBanner(
                    lastUpdated: lastUpdated ?? currentStatus.lastSeen,
                    onRetry: () => _refresh(ref),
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
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.robotOperatingMode,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<RobotMode>(
                            emptySelectionAllowed: true,
                            segments: [
                              ButtonSegment(
                                value: RobotMode.auto,
                                label: Text(l10n.robotModeAuto),
                                icon: const Icon(Icons.auto_mode_outlined),
                              ),
                              ButtonSegment(
                                value: RobotMode.manual,
                                label: Text(l10n.robotModeManual),
                                icon: const Icon(Icons.gamepad_outlined),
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
                                    final fromLabel = l10n.robotModeLabel(currentStatus.mode);
                                    final toLabel = l10n.robotModeLabel(nextMode);
                                    final ok = await _confirmAction(
                                      context,
                                      title: l10n.robotSwitchModeTitle(toLabel),
                                      message: l10n.robotSwitchModeMessage(fromLabel, toLabel),
                                      confirmLabel: l10n.robotSwitchModeConfirm,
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
                      title: l10n.robotStartConfirmTitle,
                      message: l10n.robotStartConfirmMessage(robotName),
                      confirmLabel: l10n.robotStartShort,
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
                      title: l10n.robotStopConfirmTitle,
                      message: l10n.robotStopConfirmMessage(robotName),
                      confirmLabel: l10n.robotStopShort,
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
                  onSend: (lat, lon) async {
                    final ok = await _confirmAction(
                      context,
                      title: l10n.robotSendConfirmTitle,
                      message: l10n.robotSendConfirmMessage(
                        robotName,
                        lat.toStringAsFixed(4),
                        lon.toStringAsFixed(4),
                      ),
                      confirmLabel: l10n.robotSendConfirm,
                    );
                    if (!ok || !context.mounted) return;
                    await _runGuardedCommand(
                      context,
                      ref,
                      () => ref.read(robotControllerProvider(deviceId).notifier).goTo(lat, lon),
                    );
                  },
                ),
                const SizedBox(height: 12),
                SectionHeader(title: l10n.robotCommandHistory),
                historyAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (e, _) => ErrorState(
                    message: e is ApiException
                        ? e.message
                        : l10n.robotLoadHistoryError,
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
    final l10n = context.l10n;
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
                  l10n.robotOfflineTitle,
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

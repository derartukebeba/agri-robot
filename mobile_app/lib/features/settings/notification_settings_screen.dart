import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/push/push_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/error_state.dart';
import 'models/notification_settings.dart';
import 'notification_settings_controller.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _sendingTest = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(pushServiceProvider).refreshPermissionStatus());
  }

  TimeOfDay _parseTime(String hhmm) {
    final parts = hhmm.split(':');
    final h = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 22 : 22;
    final m = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
    return TimeOfDay(hour: h.clamp(0, 23), minute: m.clamp(0, 59));
  }

  String _formatTime(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _saveSettings(NotificationSettings next) async {
    try {
      await ref
          .read(notificationSettingsControllerProvider.notifier)
          .updateSettings(next);
    } catch (e) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      final message =
          e is ApiException ? e.message : 'Could not update notification settings.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(message), backgroundColor: colors.error),
        );
    }
  }

  Future<void> _pickTime({
    required NotificationSettings current,
    required bool isStart,
  }) async {
    final initial = _parseTime(isStart ? current.quietStart : current.quietEnd);
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted = _formatTime(picked);
    await _saveSettings(
      isStart
          ? current.copyWith(quietStart: formatted)
          : current.copyWith(quietEnd: formatted),
    );
  }

  Future<void> _sendTest() async {
    if (_sendingTest) return;
    setState(() => _sendingTest = true);
    try {
      await ref.read(apiProvider).sendTestNotification();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Test notification requested.')),
        );
    } on ApiException catch (e) {
      if (!mounted) return;
      final colors = Theme.of(context).colorScheme;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: colors.error),
        );
    } finally {
      if (mounted) setState(() => _sendingTest = false);
    }
  }

  String _permissionLabel(PushPermissionStatus status) {
    switch (status) {
      case PushPermissionStatus.granted:
        return 'Allowed';
      case PushPermissionStatus.denied:
        return 'Denied';
      case PushPermissionStatus.unknown:
        return 'Not requested yet';
    }
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(notificationSettingsControllerProvider);
    final pushState = ref.watch(pushStateProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Notification settings')),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorState(
          message:
              e is ApiException ? e.message : 'Unable to load notification settings.',
          onRetry: () =>
              ref.read(notificationSettingsControllerProvider.notifier).refresh(),
        ),
        data: (settings) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.notifications_active_outlined,
                          color: pushState.permissionStatus == PushPermissionStatus.denied
                              ? colors.error
                              : colors.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Permission status', style: textTheme.titleMedium),
                              Text(
                                '${_permissionLabel(pushState.permissionStatus)}'
                                '${pushState.tokenRegistered ? '  •  Device registered' : ''}',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: pushState.permissionStatus ==
                                          PushPermissionStatus.granted
                                      ? colors.success
                                      : colors.onSurface.withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (pushState.permissionStatus == PushPermissionStatus.denied) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              ref.read(pushServiceProvider).openSystemSettings(),
                          icon: const Icon(Icons.settings_outlined),
                          label: const Text('Open system settings'),
                        ),
                      ),
                    ] else if (pushState.permissionStatus == PushPermissionStatus.unknown) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () =>
                              ref.read(pushServiceProvider).requestPermission(),
                          child: const Text('Enable notifications'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Soil and crop alerts'),
                    subtitle: const Text('Threshold warnings for moisture, pH, temperature, and battery.'),
                    value: settings.alertsEnabled,
                    onChanged: (value) =>
                        _saveSettings(settings.copyWith(alertsEnabled: value)),
                  ),
                  Divider(height: 1, color: colors.outline.withValues(alpha: 0.5)),
                  SwitchListTile(
                    title: const Text('Robot events'),
                    subtitle: const Text('Offline alerts, completed tasks, and robot errors.'),
                    value: settings.robotEventsEnabled,
                    onChanged: (value) =>
                        _saveSettings(settings.copyWith(robotEventsEnabled: value)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Quiet hours'),
                    subtitle: const Text(
                      'Silence routine alerts overnight. Critical robot errors still come through.',
                    ),
                    value: settings.quietHoursEnabled,
                    onChanged: (value) =>
                        _saveSettings(settings.copyWith(quietHoursEnabled: value)),
                  ),
                  if (settings.quietHoursEnabled) ...[
                    Divider(height: 1, color: colors.outline.withValues(alpha: 0.5)),
                    ListTile(
                      title: const Text('Start time'),
                      trailing: Text(settings.quietStart, style: textTheme.titleMedium),
                      onTap: () => _pickTime(current: settings, isStart: true),
                    ),
                    ListTile(
                      title: const Text('End time'),
                      trailing: Text(settings.quietEnd, style: textTheme.titleMedium),
                      onTap: () => _pickTime(current: settings, isStart: false),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _sendingTest ? null : _sendTest,
              icon: _sendingTest
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send_outlined),
              label: const Text('Send test notification'),
            ),
          ],
        ),
      ),
    );
  }
}

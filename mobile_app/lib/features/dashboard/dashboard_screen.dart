import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/thresholds.dart';
import '../../core/live/live_service.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/sensor_tile.dart';
import '../../core/widgets/status_dot.dart';
import '../alerts/alerts_controller.dart';
import '../alerts/models/alert_item.dart';
import '../auth/auth_controller.dart';
import 'models/device.dart';
import 'models/sensor_reading.dart';
import 'widgets/connection_indicator.dart';
import 'widgets/live_updated_text.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    final initialConn = ref.read(connectionStateProvider).valueOrNull ??
        ref.read(liveServiceProvider).currentState;
    _syncFallbackTimer(initialConn);
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    super.dispose();
  }

  void _syncFallbackTimer(LiveConnectionState conn) {
    if (conn == LiveConnectionState.connected) {
      _fallbackTimer?.cancel();
      _fallbackTimer = null;
    } else {
      _fallbackTimer ??= Timer.periodic(const Duration(seconds: 15), (_) {
        if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
        _refreshReadingsOnly();
      });
    }
  }

  void _refreshReadingsOnly() {
    final devices = ref.read(devicesProvider).valueOrNull;
    if (devices != null) {
      for (final d in devices) {
        if (d.isSoilNode) {
          ref.invalidate(latestProvider(d.deviceId));
        }
      }
    }
    ref.read(alertsControllerProvider.notifier).refresh();
  }

  Future<void> _refreshAll() async {
    ref.invalidate(devicesProvider);
    final devices = ref.read(devicesProvider).valueOrNull;
    if (devices != null) {
      for (final d in devices) {
        ref.invalidate(latestProvider(d.deviceId));
      }
    }
    await ref.read(alertsControllerProvider.notifier).refresh();
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Log out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<LiveConnectionState>>(connectionStateProvider, (_, next) {
      final state = next.valueOrNull;
      if (state != null) _syncFallbackTimer(state);
    });

    final devicesAsync = ref.watch(devicesProvider);
    final unackedCount = ref.watch(unreadAlertCountProvider);
    final latestAlert = ref.watch(latestAlertProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Field'),
        actions: [
          const ConnectionIndicator(),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Alerts',
            onPressed: () => context.go('/alerts'),
            icon: Badge(
              isLabelVisible: unackedCount > 0,
              label: Text('$unackedCount'),
              backgroundColor: colors.error,
              textColor: colors.onError,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: 'Add device',
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/devices/add'),
          ),
          PopupMenuButton<String>(
            tooltip: 'Menu',
            onSelected: (value) {
              if (value == 'fields') {
                context.push('/fields');
              } else if (value == 'missions') {
                context.push('/missions');
              } else if (value == 'operations') {
                context.push('/operations');
              } else if (value == 'notifications') {
                context.push('/settings/notifications');
              } else if (value == 'settings') {
                context.push('/settings');
              } else if (value == 'logout') {
                _confirmLogout();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'fields',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.layers_outlined),
                  title: Text('Fields'),
                ),
              ),
              PopupMenuItem(
                value: 'missions',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.route_outlined),
                  title: Text('Missions'),
                ),
              ),
              PopupMenuItem(
                value: 'operations',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.history_outlined),
                  title: Text('Operation Log'),
                ),
              ),
              PopupMenuItem(
                value: 'notifications',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.notifications_active_outlined),
                  title: Text('Notifications'),
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.settings_outlined),
                  title: Text('Settings'),
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout),
                  title: Text('Log out'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: devicesAsync.when(
        loading: () => const _DashboardSkeleton(),
        error: (e, _) => ErrorState(
          message: e is ApiException ? e.message : 'Unable to load your field devices.',
          onRetry: _refreshAll,
        ),
        data: (devices) {
          if (devices.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                children: [
                  const SizedBox(height: 100),
                  EmptyState(
                    icon: Icons.sensors,
                    title: 'No devices yet',
                    subtitle: 'Add a soil node or agricultural robot to start monitoring your field.',
                    actionLabel: 'Add device',
                    onAction: () => context.push('/devices/add'),
                  ),
                ],
              ),
            );
          }

          final onlineCount = devices.where((d) => d.online).length;

          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _SummaryRow(
                  onlineCount: onlineCount,
                  totalCount: devices.length,
                  latestAlert: latestAlert,
                  onTapAlert: () => context.go('/alerts'),
                ),
                const SizedBox(height: 16),
                for (final device in devices) ...[
                  _DeviceCard(device: device),
                  const SizedBox(height: 12),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.onlineCount,
    required this.totalCount,
    required this.latestAlert,
    required this.onTapAlert,
  });

  final int onlineCount;
  final int totalCount;
  final AlertItem? latestAlert;
  final VoidCallback onTapAlert;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  StatusDot(online: onlineCount > 0, size: 12),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$onlineCount / $totalCount online', style: textTheme.titleMedium),
                        Text(
                          'Active devices',
                          style: textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                            color: colors.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 5,
          child: Card(
            color: (latestAlert != null && !latestAlert!.acknowledged)
                ? colors.secondary.withValues(alpha: 0.35)
                : colors.surface,
            child: InkWell(
              onTap: onTapAlert,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Latest alert',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latestAlert?.message ?? 'No recent alerts',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeviceCard extends ConsumerWidget {
  const _DeviceCard({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: device.isSoilNode ? () => context.push('/device/${device.deviceId}') : null,
              borderRadius: BorderRadius.circular(8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(device.name, style: textTheme.titleMedium),
                            ),
                            const SizedBox(width: 8),
                            StatusDot(online: device.online),
                          ],
                        ),
                        const SizedBox(height: 4),
                        if (device.fieldName != null && device.fieldName!.isNotEmpty)
                          Text(
                            device.fieldName!,
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 12,
                              color: colors.onSurface.withValues(alpha: 0.7),
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (device.isSoilNode)
                    Icon(Icons.chevron_right, color: colors.primary),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (device.isSoilNode)
              _SoilSensorSection(deviceId: device.deviceId)
            else
              _RobotSection(device: device),
            const SizedBox(height: 10),
            LiveUpdatedText(
              deviceId: device.deviceId,
              fallbackTime: device.lastSeen,
            ),
          ],
        ),
      ),
    );
  }
}

class _SoilSensorSection extends ConsumerWidget {
  const _SoilSensorSection({required this.deviceId});

  final String deviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latestAsync = ref.watch(latestProvider(deviceId));

    return latestAsync.when(
      loading: () => const Column(
        children: [
          LinearProgressIndicator(),
          SizedBox(height: 8),
        ],
      ),
      error: (e, _) => Row(
        children: [
          Expanded(
            child: Text(
              e is ApiException ? e.message : 'Could not load sensor readings.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => ref.invalidate(latestProvider(deviceId)),
            child: const Text('Retry'),
          ),
        ],
      ),
      data: (reading) => _SensorGrid(
        reading: reading,
        onTapTile: () => context.push('/device/$deviceId'),
      ),
    );
  }
}

class _SensorGrid extends StatelessWidget {
  const _SensorGrid({
    required this.reading,
    required this.onTapTile,
  });

  final SensorReading reading;
  final VoidCallback onTapTile;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      SensorTile(
        icon: Icons.water_drop_outlined,
        label: 'Moisture',
        value: Formatters.number(reading.moisture),
        unit: '%',
        status: SensorThresholds.evaluateStatus('moisture', reading.moisture),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.science_outlined,
        label: 'pH',
        value: Formatters.number(reading.ph),
        status: SensorThresholds.evaluateStatus('ph', reading.ph),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.thermostat_outlined,
        label: 'Temperature',
        value: Formatters.number(reading.temp),
        unit: '°C',
        status: SensorThresholds.evaluateStatus('temp', reading.temp),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.air,
        label: 'Humidity',
        value: Formatters.number(reading.humidity),
        unit: '%',
        status: SensorThresholds.evaluateStatus('humidity', reading.humidity),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.eco_outlined,
        label: 'N',
        value: Formatters.number(reading.n),
        unit: 'mg/kg',
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.grain,
        label: 'P',
        value: Formatters.number(reading.p),
        unit: 'mg/kg',
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.spa_outlined,
        label: 'K',
        value: Formatters.number(reading.k),
        unit: 'mg/kg',
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.battery_std,
        label: 'Battery',
        value: Formatters.number(reading.battery),
        unit: 'V',
        status: SensorThresholds.evaluateStatus('battery', reading.battery),
        onTap: onTapTile,
      ),
    ];

    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 10),
              Expanded(child: tiles[i + 1]),
            ],
          ),
        ],
      ],
    );
  }
}

class _RobotSection extends StatelessWidget {
  const _RobotSection({required this.device});

  final Device device;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            'Status: ${device.online ? 'Online' : 'Offline'} (${device.kind})',
            style: textTheme.bodyMedium,
          ),
        ),
        FilledButton(
          onPressed: () => context.push('/robot/${device.deviceId}'),
          child: const Text('Control robot'),
        ),
      ],
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var i = 0; i < 2; i++) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 18,
                    width: 160,
                    decoration: BoxDecoration(
                      color: colors.secondary.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const LinearProgressIndicator(),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}

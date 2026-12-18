import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/thresholds.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/live/live_service.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/storage/offline_cache_service.dart';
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
import 'widgets/offline_status_banner.dart';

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
          ref.read(latestProvider(d.deviceId).notifier).refresh();
        }
      }
    }
    ref.read(alertsControllerProvider.notifier).refresh();
  }

  Future<void> _refreshAll() async {
    final hasNet = await ref.read(connectivityServiceProvider).checkOnline();
    if (!hasNet) {
      ref.read(networkReachableProvider.notifier).state = false;
    }
    ref.invalidate(devicesProvider);
    final devices = ref.read(devicesProvider).valueOrNull;
    if (devices != null) {
      for (final d in devices) {
        if (d.isSoilNode) {
          await ref.read(latestProvider(d.deviceId).notifier).refresh();
        }
      }
    }
    await ref.read(alertsControllerProvider.notifier).refresh();
    ref.read(liveServiceProvider).reconnectNow();
  }

  Future<void> _confirmLogout() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.authLogoutConfirmTitle),
        content: Text(l10n.authLogoutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.authLogout),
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

    final l10n = context.l10n;
    final devicesAsync = ref.watch(devicesProvider);
    final unackedCount = ref.watch(unreadAlertCountProvider);
    final latestAlert = ref.watch(latestAlertProvider);
    final isOffline = ref.watch(isOfflineProvider);
    final devicesFreshness = ref.watch(devicesFreshnessProvider);
    final devicesLastUpdated = ref.watch(devicesLastUpdatedProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboardTitle),
        actions: [
          const ConnectionIndicator(),
          const SizedBox(width: 4),
          IconButton(
            tooltip: l10n.navAlerts,
            onPressed: () => context.push('/alerts'),
            icon: Badge(
              isLabelVisible: unackedCount > 0,
              label: Text('$unackedCount'),
              backgroundColor: colors.error,
              textColor: colors.onError,
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          IconButton(
            tooltip: l10n.dashboardAddDevice,
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/devices/add'),
          ),
          PopupMenuButton<String>(
            tooltip: l10n.dashboardMenuTooltip,
            onSelected: (value) {
              if (value == 'notifications') {
                context.push('/settings/notifications');
              } else if (value == 'settings') {
                context.push('/settings');
              } else if (value == 'help') {
                context.push('/settings/help');
              } else if (value == 'logout') {
                _confirmLogout();
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'notifications',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_active_outlined),
                  title: Text(l10n.settingsNotificationsTitle),
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.settings_outlined),
                  title: Text(l10n.navSettings),
                ),
              ),
              PopupMenuItem(
                value: 'help',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.help_outline),
                  title: Text(l10n.navHelpCenter),
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.logout),
                  title: Text(l10n.authLogout),
                ),
              ),
            ],
          ),
        ],
      ),
      body: devicesAsync.when(
        loading: () => const _DashboardSkeleton(),
        error: (e, _) => Column(
          children: [
            if (isOffline)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: OfflineStatusBanner(
                  lastUpdated: devicesLastUpdated,
                  onRetry: _refreshAll,
                ),
              ),
            Expanded(
              child: ErrorState(
                message: isOffline
                    ? l10n.offlineNoCachedData
                    : (e is ApiException
                        ? e.message
                        : l10n.dashboardLoadDevicesError),
                onRetry: _refreshAll,
              ),
            ),
          ],
        ),
        data: (devices) {
          if (devices.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refreshAll,
              child: ListView(
                children: [
                  if (isOffline)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: OfflineStatusBanner(
                        lastUpdated: devicesLastUpdated,
                        onRetry: _refreshAll,
                      ),
                    ),
                  const SizedBox(height: 100),
                  EmptyState(
                    icon: Icons.sensors,
                    title: l10n.dashboardNoDevicesTitle,
                    subtitle: l10n.dashboardNoDevicesSubtitle,
                    actionLabel: l10n.dashboardAddDevice,
                    onAction: () => context.push('/devices/add'),
                  ),
                ],
              ),
            );
          }

          final showOfflineBanner =
              isOffline || devicesFreshness == DataFreshness.cached;
          final onlineCount =
              showOfflineBanner ? 0 : devices.where((d) => d.online).length;

          return RefreshIndicator(
            onRefresh: _refreshAll,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (showOfflineBanner) ...[
                  OfflineStatusBanner(
                    lastUpdated: devicesLastUpdated,
                    onRetry: _refreshAll,
                  ),
                  const SizedBox(height: 14),
                ],
                _SummaryRow(
                  onlineCount: onlineCount,
                  totalCount: devices.length,
                  latestAlert: latestAlert,
                  onTapAlert: () => context.push('/alerts'),
                ),
                const SizedBox(height: 16),
                for (final device in devices) ...[
                  _DeviceCard(device: device, parentOffline: showOfflineBanner),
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
    final l10n = context.l10n;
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
                        Text(
                          l10n.dashboardActiveDevicesCount(onlineCount, totalCount),
                          style: textTheme.titleMedium,
                        ),
                        Text(
                          l10n.dashboardActiveDevices,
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
                      l10n.dashboardLatestAlert,
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 12,
                        color: colors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      latestAlert?.message ?? l10n.dashboardNoRecentAlerts,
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
  const _DeviceCard({
    required this.device,
    required this.parentOffline,
  });

  final Device device;
  final bool parentOffline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final freshness = ref.watch(deviceFreshnessProvider(device.deviceId));
    final isCached = parentOffline || freshness == DataFreshness.cached;
    final effectiveOnline = !isCached && device.online;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: device.isSoilNode
                  ? () => context.push('/device/${device.deviceId}')
                  : null,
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
                            StatusDot(online: effectiveOnline),
                            const SizedBox(width: 8),
                            if (freshness != DataFreshness.none || isCached)
                              CachedDataBadge(isCached: isCached),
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
              _RobotSection(device: device, effectiveOnline: effectiveOnline),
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
    final l10n = context.l10n;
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
              e is ApiException ? e.message : l10n.dashboardLoadSensorsError,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          TextButton(
            onPressed: () => ref.read(latestProvider(deviceId).notifier).refresh(),
            child: Text(l10n.commonRetry),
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
    final l10n = context.l10n;
    final tiles = [
      SensorTile(
        icon: Icons.water_drop_outlined,
        label: l10n.sensorMoistureShort,
        value: Formatters.number(reading.moisture),
        unit: '%',
        status: SensorThresholds.evaluateStatus('moisture', reading.moisture),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.science_outlined,
        label: l10n.sensorPhShort,
        value: Formatters.number(reading.ph),
        status: SensorThresholds.evaluateStatus('ph', reading.ph),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.thermostat_outlined,
        label: l10n.sensorTemperature,
        value: Formatters.number(reading.temp),
        unit: '°C',
        status: SensorThresholds.evaluateStatus('temp', reading.temp),
        onTap: onTapTile,
      ),
      SensorTile(
        icon: Icons.air,
        label: l10n.sensorHumidity,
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
        label: l10n.sensorBattery,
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
  const _RobotSection({
    required this.device,
    required this.effectiveOnline,
  });

  final Device device;
  final bool effectiveOnline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final statusLabel = effectiveOnline ? l10n.commonOnline : l10n.commonOffline;

    return Row(
      children: [
        Expanded(
          child: Text(
            l10n.dashboardRobotStatusLine(
              statusLabel,
              l10n.deviceKindLabelFor(device.kind),
            ),
            style: textTheme.bodyMedium,
          ),
        ),
        FilledButton(
          onPressed: () => context.push('/robot/${device.deviceId}'),
          child: Text(l10n.dashboardControlRobot),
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

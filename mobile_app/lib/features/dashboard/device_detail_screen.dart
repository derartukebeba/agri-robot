import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/thresholds.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/responsive_web_shell.dart';
import '../../core/widgets/status_dot.dart';
import '../alerts/alerts_controller.dart';
import '../alerts/models/alert_rule.dart';
import 'helpers/series_stats.dart';
import 'models/device.dart';
import 'models/series_point.dart';
import 'widgets/offline_status_banner.dart';

class DeviceDetailScreen extends ConsumerStatefulWidget {
  const DeviceDetailScreen({super.key, required this.deviceId});

  final String deviceId;

  @override
  ConsumerState<DeviceDetailScreen> createState() => _DeviceDetailScreenState();
}

class _DeviceDetailScreenState extends ConsumerState<DeviceDetailScreen> {
  String _metric = 'moisture';
  String _range = '24h';

  static const _ranges = ['1h', '24h', '7d', '30d'];

  Device? _findDevice(List<Device>? devices) {
    if (devices == null) return null;
    for (final d in devices) {
      if (d.deviceId == widget.deviceId) return d;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final devices = ref.watch(devicesProvider).valueOrNull;
    final device = _findDevice(devices);
    final rules =
        ref.watch(alertRulesControllerProvider).valueOrNull ?? const <AlertRule>[];
    final isOffline = ref.watch(isOfflineProvider);
    final freshness = ref.watch(deviceFreshnessProvider(widget.deviceId));
    final lastUpdated = ref.watch(deviceLastUpdatedProvider(widget.deviceId));
    final isCached = isOffline || freshness == DataFreshness.cached;
    final effectiveOnline = !isCached && (device?.online ?? false);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final metrics = [
      ('moisture', l10n.sensorMoistureShort),
      ('ph', l10n.sensorPhShort),
      ('temp', l10n.sensorTemperature),
      ('humidity', l10n.sensorHumidity),
      ('npk', l10n.sensorNpkShort),
      ('battery', l10n.sensorBattery),
    ];

    final inWebShell = WebShellScope.isActive(context);

    return Scaffold(
      backgroundColor: inWebShell ? ResponsiveWebShell.canvasBg : null,
      appBar: inWebShell
          ? null
          : AppBar(
              title: Text(device?.name ?? widget.deviceId),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isCached) ...[
            OfflineStatusBanner(
              lastUpdated: lastUpdated ?? device?.lastSeen,
              onRetry: () => ref.read(latestProvider(widget.deviceId).notifier).refresh(),
            ),
            const SizedBox(height: 12),
          ],
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  StatusDot(online: effectiveOnline, size: 12),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              effectiveOnline ? l10n.commonOnline : l10n.commonOffline,
                              style: textTheme.titleMedium,
                            ),
                            const SizedBox(width: 8),
                            if (freshness != DataFreshness.none || isCached)
                              CachedDataBadge(isCached: isCached),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (device?.fieldName != null &&
                                device!.fieldName!.isNotEmpty)
                              device.fieldName!,
                            Formatters.lastSeenLocalized(
                              lastUpdated ?? device?.lastSeen,
                              l10n,
                            ),
                          ].join('  •  '),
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
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in metrics) ...[
                  ChoiceChip(
                    label: Text(item.$2),
                    selected: _metric == item.$1,
                    onSelected: (_) => setState(() => _metric = item.$1),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<String>(
              segments: [
                for (final r in _ranges) ButtonSegment(value: r, label: Text(r)),
              ],
              selected: {_range},
              onSelectionChanged: (selection) =>
                  setState(() => _range = selection.first),
            ),
          ),
          const SizedBox(height: 16),
          if (_metric == 'npk')
            _NpkChartSection(deviceId: widget.deviceId, range: _range)
          else
            _SingleMetricChartSection(
              deviceId: widget.deviceId,
              metric: _metric,
              range: _range,
              rules: rules
                  .where((r) =>
                      r.enabled &&
                      r.deviceId == widget.deviceId &&
                      r.metric == _metric)
                  .toList(),
            ),
        ],
      ),
    );
  }
}

class _SingleMetricChartSection extends ConsumerWidget {
  const _SingleMetricChartSection({
    required this.deviceId,
    required this.metric,
    required this.range,
    required this.rules,
  });

  final String deviceId;
  final String metric;
  final String range;
  final List<AlertRule> rules;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final seriesAsync = ref.watch(seriesProvider((deviceId, metric, range)));
    final meta = SensorThresholds.metaFor(metric);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return seriesAsync.when(
      loading: () => const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorState(
        message: e is ApiException ? e.message : l10n.detailLoadChartError,
        onRetry: () => ref.invalidate(seriesProvider((deviceId, metric, range))),
      ),
      data: (points) {
        if (points.isEmpty) {
          return SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.show_chart,
              title: l10n.detailNoData,
            ),
          );
        }

        final stats = SeriesStats.fromPoints(points)!;
        final unitSuffix = meta.unit.isEmpty ? '' : ' ${meta.unit}';
        final minX = points.first.time.millisecondsSinceEpoch.toDouble();
        final maxX = points.last.time.millisecondsSinceEpoch.toDouble();
        final xSpan = (maxX - minX).abs();

        return Column(
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
                child: SizedBox(
                  height: 240,
                  child: LineChart(
                    LineChartData(
                      minX: minX,
                      maxX: xSpan == 0 ? minX + 1 : maxX,
                      gridData: FlGridData(
                        drawVerticalLine: false,
                        getDrawingHorizontalLine: (_) => FlLine(
                          color: colors.outline.withValues(alpha: 0.4),
                          strokeWidth: 1,
                        ),
                      ),
                      borderData: FlBorderData(show: false),
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false)),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                            getTitlesWidget: (value, _) => Text(
                              Formatters.number(value),
                              style: textTheme.bodyMedium?.copyWith(fontSize: 10),
                            ),
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 28,
                            interval: xSpan > 0 ? xSpan / 3 : 1,
                            getTitlesWidget: (value, metaTitle) {
                              if (value == metaTitle.min ||
                                  value == metaTitle.max) {
                                return const SizedBox.shrink();
                              }
                              final dt = DateTime.fromMillisecondsSinceEpoch(
                                  value.toInt());
                              return Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  Formatters.chartAxisTime(dt, range),
                                  style:
                                      textTheme.bodyMedium?.copyWith(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      extraLinesData: ExtraLinesData(
                        horizontalLines: [
                          for (final rule in rules)
                            HorizontalLine(
                              y: rule.threshold,
                              color: colors.error,
                              strokeWidth: 1.5,
                              dashArray: [6, 4],
                              label: HorizontalLineLabel(
                                show: true,
                                alignment: Alignment.topRight,
                                style: textTheme.bodyMedium?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: colors.error,
                                ),
                                labelResolver: (_) =>
                                    '${rule.operator} ${Formatters.number(rule.threshold)}$unitSuffix',
                              ),
                            ),
                        ],
                      ),
                      lineTouchData: LineTouchData(
                        touchTooltipData: LineTouchTooltipData(
                          getTooltipColor: (_) => colors.primary,
                          getTooltipItems: (spots) => spots.map((spot) {
                            final dt = DateTime.fromMillisecondsSinceEpoch(
                                spot.x.toInt());
                            return LineTooltipItem(
                              '${Formatters.number(spot.y)}$unitSuffix\n${Formatters.chartTooltipTime(dt)}',
                              TextStyle(color: colors.onPrimary, fontSize: 12),
                            );
                          }).toList(),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          isCurved: true,
                          preventCurveOverShooting: true,
                          color: colors.primary,
                          barWidth: 2.5,
                          dotData: FlDotData(show: points.length <= 1),
                          belowBarData: BarAreaData(
                            show: true,
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                colors.secondary.withValues(alpha: 0.65),
                                colors.secondary.withValues(alpha: 0.05),
                              ],
                            ),
                          ),
                          spots: [
                            for (final p in points)
                              FlSpot(
                                  p.time.millisecondsSinceEpoch.toDouble(), p.value),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _StatsRow(
              label: l10n.metricLabel(metric),
              stats: stats,
              unit: meta.unit,
            ),
          ],
        );
      },
    );
  }
}

class _NpkChartSection extends ConsumerWidget {
  const _NpkChartSection({
    required this.deviceId,
    required this.range,
  });

  final String deviceId;
  final String range;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final npkAsync = ref.watch(npkSeriesProvider((deviceId, range)));
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return npkAsync.when(
      loading: () => const SizedBox(
        height: 240,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => ErrorState(
        message: e is ApiException ? e.message : l10n.detailLoadNpkError,
        onRetry: () => ref.invalidate(npkSeriesProvider((deviceId, range))),
      ),
      data: (map) {
        final nPoints = map['n'] ?? const <SeriesPoint>[];
        final pPoints = map['p'] ?? const <SeriesPoint>[];
        final kPoints = map['k'] ?? const <SeriesPoint>[];
        final allPoints = [...nPoints, ...pPoints, ...kPoints];

        if (allPoints.isEmpty) {
          return SizedBox(
            height: 240,
            child: EmptyState(
              icon: Icons.show_chart,
              title: l10n.detailNoData,
            ),
          );
        }

        allPoints.sort((a, b) => a.time.compareTo(b.time));
        final minX = allPoints.first.time.millisecondsSinceEpoch.toDouble();
        final maxX = allPoints.last.time.millisecondsSinceEpoch.toDouble();
        final xSpan = (maxX - minX).abs();

        final nColor = colors.primary;
        final pColor = colors.warning;
        final kColor = colors.onSurface;

        final nStats = SeriesStats.fromPoints(nPoints);
        final pStats = SeriesStats.fromPoints(pPoints);
        final kStats = SeriesStats.fromPoints(kPoints);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 16, 12),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _LegendItem(label: 'N', color: nColor),
                        const SizedBox(width: 16),
                        _LegendItem(label: 'P', color: pColor),
                        const SizedBox(width: 16),
                        _LegendItem(label: 'K', color: kColor),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 220,
                      child: LineChart(
                        LineChartData(
                          minX: minX,
                          maxX: xSpan == 0 ? minX + 1 : maxX,
                          gridData: FlGridData(
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: colors.outline.withValues(alpha: 0.4),
                              strokeWidth: 1,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false)),
                            leftTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 42,
                                getTitlesWidget: (value, _) => Text(
                                  Formatters.number(value),
                                  style:
                                      textTheme.bodyMedium?.copyWith(fontSize: 10),
                                ),
                              ),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                interval: xSpan > 0 ? xSpan / 3 : 1,
                                getTitlesWidget: (value, metaTitle) {
                                  if (value == metaTitle.min ||
                                      value == metaTitle.max) {
                                    return const SizedBox.shrink();
                                  }
                                  final dt = DateTime.fromMillisecondsSinceEpoch(
                                      value.toInt());
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      Formatters.chartAxisTime(dt, range),
                                      style: textTheme.bodyMedium
                                          ?.copyWith(fontSize: 10),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          lineTouchData: LineTouchData(
                            touchTooltipData: LineTouchTooltipData(
                              getTooltipColor: (_) => colors.primary,
                              getTooltipItems: (spots) => spots.map((spot) {
                                final dt = DateTime.fromMillisecondsSinceEpoch(
                                    spot.x.toInt());
                                final label = switch (spot.barIndex) {
                                  0 => 'N',
                                  1 => 'P',
                                  _ => 'K',
                                };
                                return LineTooltipItem(
                                  '$label: ${Formatters.number(spot.y)} mg/kg\n${Formatters.chartTooltipTime(dt)}',
                                  TextStyle(color: colors.onPrimary, fontSize: 12),
                                );
                              }).toList(),
                            ),
                          ),
                          lineBarsData: [
                            _npkBar(nPoints, nColor),
                            _npkBar(pPoints, pColor),
                            _npkBar(kPoints, kColor),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (nStats != null) ...[
              const SizedBox(height: 12),
              _StatsRow(label: l10n.sensorNitrogen, stats: nStats, unit: 'mg/kg'),
            ],
            if (pStats != null) ...[
              const SizedBox(height: 12),
              _StatsRow(
                  label: l10n.sensorPhosphorus, stats: pStats, unit: 'mg/kg'),
            ],
            if (kStats != null) ...[
              const SizedBox(height: 12),
              _StatsRow(label: l10n.sensorPotassium, stats: kStats, unit: 'mg/kg'),
            ],
          ],
        );
      },
    );
  }

  LineChartBarData _npkBar(List<SeriesPoint> points, Color color) {
    return LineChartBarData(
      isCurved: true,
      preventCurveOverShooting: true,
      color: color,
      barWidth: 2.2,
      dotData: FlDotData(show: points.length <= 1),
      spots: [
        for (final p in points)
          FlSpot(p.time.millisecondsSinceEpoch.toDouble(), p.value),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 10, color: color),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({
    required this.label,
    required this.stats,
    required this.unit,
  });

  final String label;
  final SeriesStats stats;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final unitSuffix = unit.isEmpty ? '' : ' $unit';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _StatCell(
                    title: l10n.detailStatMin,
                    value: '${Formatters.number(stats.min)}$unitSuffix',
                  ),
                ),
                Expanded(
                  child: _StatCell(
                    title: l10n.detailStatAvg,
                    value: '${Formatters.number(stats.avg)}$unitSuffix',
                  ),
                ),
                Expanded(
                  child: _StatCell(
                    title: l10n.detailStatMax,
                    value: '${Formatters.number(stats.max)}$unitSuffix',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  const _StatCell({required this.title, required this.value});

  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: textTheme.bodyMedium?.copyWith(
            fontSize: 12,
            color: colors.onSurface.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 2),
        Text(value, style: textTheme.titleMedium),
      ],
    );
  }
}

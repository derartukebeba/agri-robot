import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/geo/geo_utils.dart';
import '../../core/live/live_event.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/addis_time_utils.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../dashboard/models/device.dart';
import '../map/models/mission_model.dart';
import '../robot/models/robot_capabilities.dart';
import 'models/operation_log_model.dart';
import 'models/operation_summary.dart';
import 'utils/operations_csv_exporter.dart';

enum OperationPeriod {
  today('Today', 1),
  week('7 days', 7),
  month('30 days', 30);

  const OperationPeriod(this.label, this.days);

  final String label;
  final int days;
}

class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key});

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen>
    with SingleTickerProviderStateMixin {
  static const int _pageSize = 25;
  static const List<MissionTaskType?> _tabs = [
    null, // All
    MissionTaskType.monitor,
    MissionTaskType.seed,
    MissionTaskType.weed,
    MissionTaskType.spray,
  ];

  late final TabController _tabController;

  MissionTaskType? _selectedType;
  String? _selectedDeviceId;
  OperationPeriod _period = OperationPeriod.week;

  final List<OperationLogModel> _items = [];
  OperationSummary? _summary;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) return;
      final nextType = _tabs[_tabController.index];
      if (nextType != _selectedType) {
        setState(() => _selectedType = nextType);
        _load(reset: true);
      }
    });
    _load(reset: true);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  ({DateTime from, DateTime to}) _periodWindow() {
    final nowUtc = DateTime.now().toUtc();
    if (_period == OperationPeriod.today) {
      final addisNow = AddisTimeUtils.nowAddis(nowUtc);
      final startUtc = AddisTimeUtils.addisWallClockToUtc(
        year: addisNow.year,
        month: addisNow.month,
        day: addisNow.day,
        hour: 0,
        minute: 0,
      );
      return (from: startUtc, to: nowUtc);
    }
    return (
      from: nowUtc.subtract(Duration(days: _period.days)),
      to: nowUtc,
    );
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    }

    final window = _periodWindow();
    final api = ref.read(apiProvider);
    try {
      final offset = reset ? 0 : _items.length;
      final opsFuture = api.operations(
        deviceId: _selectedDeviceId,
        type: _selectedType?.apiValue,
        from: window.from,
        to: window.to,
        limit: _pageSize,
        offset: offset,
      );
      final summaryFuture = reset
          ? api
              .operationsSummary(
                deviceId: _selectedDeviceId,
                from: window.from,
                to: window.to,
              )
              .catchError((_) => const OperationSummary())
          : Future.value(_summary ?? const OperationSummary());

      final fetched = await opsFuture;
      final summary = await summaryFuture;

      if (!mounted) return;
      setState(() {
        if (reset) {
          _items
            ..clear()
            ..addAll(fetched);
          _summary = summary;
        } else {
          _items.addAll(fetched);
        }
        _hasMore = fetched.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = ApiException.friendlyMessage(e);
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _shareCsv() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No operation rows to export.')),
      );
      return;
    }
    final csv = OperationsCsvExporter.toCsv(_items);
    final bytes = Uint8List.fromList(utf8.encode(csv));
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            bytes,
            mimeType: 'text/csv',
            name: 'agri_operations_report.csv',
          ),
        ],
        fileNameOverrides: const ['agri_operations_report.csv'],
        subject: 'Agri Robot Operations Report',
      ),
    );
  }

  void _showOnMap(OperationLogModel item) {
    if (item.lat == null || item.lon == null) return;
    ref.read(mapFocusTargetProvider.notifier).state =
        GeoPoint(item.lat!, item.lon!);
    context.go('/map');
  }

  void _handleLiveOperation(OperationLogModel op) {
    if (_selectedDeviceId != null && op.deviceId != _selectedDeviceId) {
      return;
    }
    setState(() {
      _summary = (_summary ?? const OperationSummary()).applyLiveOperation(op);
      if (_selectedType == null || op.type == _selectedType) {
        final exists = op.id > 0 && _items.any((e) => e.id == op.id);
        if (!exists) {
          _items.insert(0, op);
        }
      }
    });
  }

  bool _isModuleInstalled(
    MissionTaskType? tabType,
    List<Device> robots,
  ) {
    if (tabType == null || tabType == MissionTaskType.monitor) return true;
    final targetId =
        _selectedDeviceId ?? (robots.isNotEmpty ? robots.first.deviceId : null);
    if (targetId == null) return false;
    final caps = ref.watch(robotCapabilitiesProvider(targetId)).valueOrNull ??
        const RobotCapabilities();
    return caps.isActive(tabType.apiValue);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<LiveEvent>>(liveEventsProvider, (_, next) {
      final ev = next.valueOrNull;
      if (ev is OperationEvent) {
        _handleLiveOperation(ev.operation);
      }
    });

    final cs = Theme.of(context).colorScheme;
    final devicesAsync = ref.watch(devicesProvider);
    final robots = (devicesAsync.valueOrNull ?? const <Device>[])
        .where((d) => !d.isSoilNode)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Operation Log'),
        actions: [
          IconButton(
            tooltip: 'Share report',
            icon: const Icon(Icons.ios_share_outlined),
            onPressed: _shareCsv,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: cs.onPrimary,
          unselectedLabelColor: cs.onPrimary.withValues(alpha: 0.7),
          indicatorColor: cs.secondary,
          tabs: const [
            Tab(text: 'All'),
            Tab(text: 'Monitor'),
            Tab(text: 'Seed'),
            Tab(text: 'Weed'),
            Tab(text: 'Spray'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<OperationPeriod>(
                    segments: [
                      for (final p in OperationPeriod.values)
                        ButtonSegment(value: p, label: Text(p.label)),
                    ],
                    selected: {_period},
                    onSelectionChanged: (sel) {
                      setState(() => _period = sel.first);
                      _load(reset: true);
                    },
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: DropdownButtonFormField<String?>(
              initialValue: _selectedDeviceId,
              decoration: const InputDecoration(
                labelText: 'Robot',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('All robots'),
                ),
                for (final r in robots)
                  DropdownMenuItem<String?>(
                    value: r.deviceId,
                    child: Text(r.name),
                  ),
              ],
              onChanged: (val) {
                setState(() => _selectedDeviceId = val);
                _load(reset: true);
              },
            ),
          ),
          _SummaryHeader(summary: _summary ?? const OperationSummary()),
          const Divider(height: 1),
          Expanded(
            child: _buildBody(cs, robots),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ColorScheme cs, List<Device> robots) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ErrorState(
        message: _error!,
        onRetry: () => _load(reset: true),
      );
    }
    if (_items.isEmpty) {
      final installed = _isModuleInstalled(_selectedType, robots);
      if (!installed && _selectedType != null) {
        final msg = switch (_selectedType!) {
          MissionTaskType.seed => 'Seeding module not installed yet',
          MissionTaskType.weed => 'Weeding module not installed yet',
          MissionTaskType.spray => 'Spraying module not installed yet',
          MissionTaskType.monitor => 'No operations recorded',
        };
        return EmptyState(
          icon: Icons.extension_off_outlined,
          title: msg,
          subtitle:
              'Logs will appear here automatically once the robot reports ${_selectedType!.label.toLowerCase()} hardware active.',
        );
      }
      return const EmptyState(
        icon: Icons.history_outlined,
        title: 'No operations recorded',
        subtitle: 'Operations for the selected period appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _items.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _items.length) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: () => _load(reset: false),
                        child: const Text('Load more'),
                      ),
              ),
            );
          }

          final op = _items[index];
          final localTs = AddisTimeUtils.toAddisWallClock(op.ts);
          final timeStr = DateFormat('MMM d, HH:mm').format(localTs);
          final hasCoords = op.lat != null && op.lon != null;
          final badgeColor = _colorForType(op.type, cs);

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: badgeColor.withValues(alpha: 0.14),
                    foregroundColor: badgeColor,
                    child: Icon(_iconForType(op.type)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              op.type.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              op.deviceId,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            const Spacer(),
                            Text(
                              timeStr,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          op.formattedSummary(),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (hasCoords) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${op.lat!.toStringAsFixed(5)}, ${op.lon!.toStringAsFixed(5)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(color: cs.onSurfaceVariant),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () => _showOnMap(op),
                                icon: const Icon(Icons.map_outlined, size: 16),
                                label: const Text('Show on map'),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  IconData _iconForType(MissionTaskType type) {
    switch (type) {
      case MissionTaskType.monitor:
        return Icons.sensors_outlined;
      case MissionTaskType.seed:
        return Icons.grass_outlined;
      case MissionTaskType.weed:
        return Icons.content_cut_outlined;
      case MissionTaskType.spray:
        return Icons.water_drop_outlined;
    }
  }

  Color _colorForType(MissionTaskType type, ColorScheme cs) {
    switch (type) {
      case MissionTaskType.monitor:
        return cs.primary;
      case MissionTaskType.seed:
        return cs.success;
      case MissionTaskType.weed:
        return cs.warning;
      case MissionTaskType.spray:
        return cs.error;
    }
  }
}

class _SummaryHeader extends StatelessWidget {
  const _SummaryHeader({required this.summary});

  final OperationSummary summary;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final liquidBreakdown = summary.sprayMlByLiquid.entries
        .map((e) => '${e.key}: ${(e.value / 1000).toStringAsFixed(2)} L')
        .join(', ');

    return SizedBox(
      height: 86,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        children: [
          _StatPill(
            icon: Icons.sensors,
            label: 'Monitoring',
            value: '${summary.monitorRuns} runs',
            color: cs.primary,
          ),
          const SizedBox(width: 10),
          _StatPill(
            icon: Icons.grass,
            label: 'Seeds planted',
            value: '${summary.seedCount} (${summary.seedAreaM2.toStringAsFixed(0)} m²)',
            color: cs.success,
          ),
          const SizedBox(width: 10),
          _StatPill(
            icon: Icons.content_cut,
            label: 'Weeds removed',
            value: '${summary.weedsRemoved}/${summary.weedsDetected}',
            color: cs.warning,
          ),
          const SizedBox(width: 10),
          _StatPill(
            icon: Icons.water_drop,
            label: 'Liquid sprayed',
            value: liquidBreakdown.isEmpty
                ? '${summary.totalSprayLiters.toStringAsFixed(2)} L'
                : liquidBreakdown,
            color: cs.error,
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.secondary.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.secondary),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                value,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

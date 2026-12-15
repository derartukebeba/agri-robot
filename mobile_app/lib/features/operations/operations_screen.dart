import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/geo/geo_utils.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/utils/addis_time_utils.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../dashboard/models/device.dart';
import '../map/models/mission_model.dart';
import 'models/operation_log_model.dart';

class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key});

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  static const int _pageSize = 25;

  MissionTaskType? _selectedType; // null == All
  String? _selectedDeviceId;
  DateTimeRange? _dateRange;

  final List<OperationLogModel> _items = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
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

    try {
      final offset = reset ? 0 : _items.length;
      final fetched = await ref.read(apiProvider).operations(
            deviceId: _selectedDeviceId,
            type: _selectedType?.apiValue,
            from: _dateRange?.start,
            to: _dateRange?.end.add(const Duration(days: 1)),
            limit: _pageSize,
            offset: offset,
          );
      if (!mounted) return;
      setState(() {
        if (reset) {
          _items
            ..clear()
            ..addAll(fetched);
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

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 1),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
      _load(reset: true);
    }
  }

  void _showOnMap(OperationLogModel item) {
    if (item.lat == null || item.lon == null) return;
    ref.read(mapFocusTargetProvider.notifier).state =
        GeoPoint(item.lat!, item.lon!);
    context.go('/map');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final devicesAsync = ref.watch(devicesProvider);
    final robots = (devicesAsync.valueOrNull ?? const <Device>[])
        .where((d) => !d.isSoilNode)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Operation Log'),
        actions: [
          if (_dateRange != null)
            IconButton(
              tooltip: 'Clear dates',
              icon: const Icon(Icons.event_busy_outlined),
              onPressed: () {
                setState(() => _dateRange = null);
                _load(reset: true);
              },
            ),
          IconButton(
            tooltip: 'Filter date range',
            icon: const Icon(Icons.date_range_outlined),
            onPressed: _pickDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: const Text('All'),
                      selected: _selectedType == null,
                      onSelected: (_) {
                        setState(() => _selectedType = null);
                        _load(reset: true);
                      },
                    ),
                  ),
                  for (final t in MissionTaskType.values)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(t.label),
                        selected: _selectedType == t,
                        onSelected: (_) {
                          setState(() => _selectedType = t);
                          _load(reset: true);
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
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
                if (_dateRange != null) ...[
                  const SizedBox(width: 8),
                  Chip(
                    label: Text(
                      '${DateFormat('MMM d').format(_dateRange!.start)} - '
                      '${DateFormat('MMM d').format(_dateRange!.end)}',
                    ),
                    onDeleted: () {
                      setState(() => _dateRange = null);
                      _load(reset: true);
                    },
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _buildBody(cs),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ColorScheme cs) {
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
      final isInactiveModule = _selectedType != null &&
          _selectedType != MissionTaskType.monitor;
      return EmptyState(
        icon: isInactiveModule
            ? Icons.extension_off_outlined
            : Icons.history_outlined,
        title: isInactiveModule
            ? 'These modules are not active yet'
            : 'No operations recorded',
        subtitle: isInactiveModule
            ? '${_selectedType!.label} hardware support is coming soon.'
            : 'Completed robot monitoring tasks will appear here.',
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

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    backgroundColor: cs.secondary,
                    foregroundColor: cs.primary,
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
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          timeStr,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (hasCoords) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${op.lat!.toStringAsFixed(5)}, ${op.lon!.toStringAsFixed(5)}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ],
                        if (op.details != null && op.details!.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(op.details!),
                        ],
                        if (hasCoords) ...[
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () => _showOnMap(op),
                              icon: const Icon(Icons.map_outlined, size: 18),
                              label: const Text('Show on map'),
                            ),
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
}

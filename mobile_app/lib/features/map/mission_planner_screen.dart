import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../core/constants/robot_constants.dart';
import '../../core/geo/geo_utils.dart';
import '../../core/map/offline_map_service.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import 'models/field_model.dart';
import 'models/mission_model.dart';

class MissionPlannerScreen extends ConsumerStatefulWidget {
  const MissionPlannerScreen({
    super.key,
    this.missionId,
  });

  final int? missionId;

  @override
  ConsumerState<MissionPlannerScreen> createState() =>
      _MissionPlannerScreenState();
}

class _MissionPlannerScreenState extends ConsumerState<MissionPlannerScreen> {
  final _nameCtrl = TextEditingController();
  final _mapController = MapController();

  int? _selectedFieldId;
  MissionTaskType _taskType = MissionTaskType.monitor;
  final List<GeoPoint> _waypoints = [];
  bool _saving = false;
  bool _generating = false;
  bool _hydrated = false;
  double _lastSpacingMeters = 5.0;
  double _lastAngleDegrees = 0.0;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _hydrateIfNeeded(List<MissionModel> missions, List<FieldModel> fields) {
    if (_hydrated) return;
    if (widget.missionId != null) {
      final match = missions.where((m) => m.id == widget.missionId).firstOrNull;
      if (match != null) {
        _hydrated = true;
        _nameCtrl.text = match.name;
        _selectedFieldId = match.fieldId;
        _taskType = match.taskType;
        _waypoints
          ..clear()
          ..addAll(match.waypoints);
      }
    } else if (_selectedFieldId == null && fields.isNotEmpty) {
      _selectedFieldId = fields.first.id;
      _hydrated = true;
    }
  }

  FieldModel? _currentField(List<FieldModel> fields) {
    if (_selectedFieldId == null) return null;
    return fields.where((f) => f.id == _selectedFieldId).firstOrNull;
  }

  LatLng _initialCenter(FieldModel? field) {
    if (_waypoints.isNotEmpty) {
      final c = GeoUtils.centroid(_waypoints)!;
      return LatLng(c.lat, c.lon);
    }
    if (field != null && field.boundary.isNotEmpty) {
      final c = GeoUtils.centroid(field.boundary)!;
      return LatLng(c.lat, c.lon);
    }
    return const LatLng(
      RobotConstants.defaultCenterLat,
      RobotConstants.defaultCenterLon,
    );
  }

  void _onMapTap(TapPosition _, LatLng latLng, FieldModel? field) {
    if (field == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a field first.')),
      );
      return;
    }
    if (_waypoints.length >= RobotConstants.maxMissionWaypoints) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Maximum ${RobotConstants.maxMissionWaypoints} waypoints reached.',
          ),
        ),
      );
      return;
    }
    final candidate = GeoPoint(latLng.latitude, latLng.longitude);
    if (!GeoUtils.isPointInPolygon(candidate, field.boundary)) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Waypoint must be inside the selected field boundary.'),
          ),
        );
      return;
    }
    setState(() => _waypoints.add(candidate));
  }

  void _dragWaypoint(
    int index,
    DragUpdateDetails details,
    FieldModel? field,
  ) {
    final camera = _mapController.camera;
    final currentLatLng = LatLng(_waypoints[index].lat, _waypoints[index].lon);
    final px = camera.projectAtZoom(currentLatLng, camera.zoom);
    final moved = camera.unprojectAtZoom(px + details.delta, camera.zoom);
    final candidate = GeoPoint(moved.latitude, moved.longitude);
    if (field != null && !GeoUtils.isPointInPolygon(candidate, field.boundary)) {
      return;
    }
    setState(() => _waypoints[index] = candidate);
  }

  Future<void> _openGenerateRowsDialog(FieldModel? field) async {
    if (field == null || field.boundary.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a valid field first.')),
      );
      return;
    }

    final spacingCtrl =
        TextEditingController(text: _lastSpacingMeters.toStringAsFixed(1));
    final angleCtrl =
        TextEditingController(text: _lastAngleDegrees.toStringAsFixed(0));

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Generate rows'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: spacingCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Row spacing (meters)',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: angleCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Angle (degrees, 0-180)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Generate'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;
    final spacing = double.tryParse(spacingCtrl.text.trim()) ?? 5.0;
    final angle = double.tryParse(angleCtrl.text.trim()) ?? 0.0;
    if (spacing < 0.5) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Row spacing must be at least 0.5 m.')),
      );
      return;
    }

    _lastSpacingMeters = spacing;
    _lastAngleDegrees = angle;
    setState(() => _generating = true);

    try {
      final generated = await compute(
        GeoUtils.generateRowsIsolate,
        RowGenerationParams(
          boundary: field.boundary,
          spacingMeters: spacing,
          angleDegrees: angle,
          maxWaypoints: RobotConstants.maxMissionWaypoints,
        ),
      );
      if (!mounted) return;
      if (generated.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Field is too small for the chosen row spacing.'),
          ),
        );
      } else {
        setState(() {
          _waypoints
            ..clear()
            ..addAll(generated);
        });
      }
    } finally {
      if (mounted) setState(() => _generating = false);
    }
  }

  void _openWaypointsSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Waypoints (${_waypoints.length})',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    TextButton(
                      onPressed: _waypoints.isEmpty
                          ? null
                          : () {
                              setState(() => _waypoints.clear());
                              setSheetState(() {});
                            },
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _waypoints.isEmpty
                    ? const Center(child: Text('No waypoints yet.'))
                    : ReorderableListView.builder(
                        itemCount: _waypoints.length,
                        onReorderItem: (oldIndex, newIndex) {
                          setState(() {
                            final item = _waypoints.removeAt(oldIndex);
                            _waypoints.insert(newIndex, item);
                          });
                          setSheetState(() {});
                        },
                        itemBuilder: (ctx, idx) {
                          final p = _waypoints[idx];
                          return ListTile(
                            key: ValueKey('wp-$idx-${p.lat}-${p.lon}'),
                            leading: CircleAvatar(
                              radius: 14,
                              child: Text('${idx + 1}'),
                            ),
                            title: Text(
                              '${p.lat.toStringAsFixed(5)}, ${p.lon.toStringAsFixed(5)}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  onPressed: () {
                                    setState(() => _waypoints.removeAt(idx));
                                    setSheetState(() {});
                                  },
                                ),
                                const Icon(Icons.drag_handle),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a mission name.')),
      );
      return;
    }
    if (_selectedFieldId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a field.')),
      );
      return;
    }
    if (_waypoints.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 2 waypoints.')),
      );
      return;
    }

    setState(() => _saving = true);
    final payload = _waypoints.map((w) => w.toList()).toList();
    try {
      final api = ref.read(apiProvider);
      if (widget.missionId == null) {
        await api.createMission(
          name: name,
          fieldId: _selectedFieldId!,
          waypoints: payload,
          taskType: _taskType.apiValue,
        );
      } else {
        await api.updateMission(
          widget.missionId!,
          name: name,
          fieldId: _selectedFieldId!,
          waypoints: payload,
          taskType: _taskType.apiValue,
        );
      }
      ref.invalidate(missionsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.missionId == null ? 'Mission saved' : 'Mission updated',
          ),
        ),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.friendlyMessage(e))),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatDuration(Duration d) {
    if (d.inMinutes < 1) return '${d.inSeconds} sec';
    final hrs = d.inHours;
    final mins = d.inMinutes % 60;
    if (hrs > 0) return '${hrs}h ${mins}m';
    return '$mins min';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fields = ref.watch(fieldsProvider).valueOrNull ?? const <FieldModel>[];
    final missions =
        ref.watch(missionsProvider).valueOrNull ?? const <MissionModel>[];
    _hydrateIfNeeded(missions, fields);
    final field = _currentField(fields);

    final fieldLatLngs =
        field?.boundary.map((p) => LatLng(p.lat, p.lon)).toList() ??
            const <LatLng>[];
    final wpLatLngs =
        _waypoints.map((p) => LatLng(p.lat, p.lon)).toList();
    final totalMeters = GeoUtils.polylineLengthMeters(_waypoints);
    final eta = GeoUtils.estimateDuration(
      _waypoints,
      speedMetersPerSecond: RobotConstants.defaultSpeedMetersPerSecond,
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.missionId == null ? 'Plan Mission' : 'Edit Mission'),
        actions: [
          IconButton(
            tooltip: 'Waypoint list & reorder',
            onPressed: _openWaypointsSheet,
            icon: const Icon(Icons.format_list_numbered),
          ),
          IconButton(
            tooltip: 'Undo waypoint',
            onPressed: _waypoints.isEmpty
                ? null
                : () => setState(() => _waypoints.removeLast()),
            icon: const Icon(Icons.undo),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Column(
              children: [
                AppTextField(
                  controller: _nameCtrl,
                  label: 'Mission name',
                  icon: Icons.route_outlined,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: fields.any((f) => f.id == _selectedFieldId)
                            ? _selectedFieldId
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'Field',
                          isDense: true,
                        ),
                        items: [
                          for (final f in fields)
                            DropdownMenuItem(value: f.id, child: Text(f.name)),
                        ],
                        onChanged: (val) {
                          setState(() {
                            _selectedFieldId = val;
                            _waypoints.clear();
                          });
                          final nextField = fields
                              .where((f) => f.id == val)
                              .firstOrNull;
                          if (nextField != null &&
                              nextField.boundary.isNotEmpty) {
                            final c = GeoUtils.centroid(nextField.boundary)!;
                            _mapController.move(LatLng(c.lat, c.lon), 16);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<MissionTaskType>(
                        initialValue: _taskType,
                        decoration: const InputDecoration(
                          labelText: 'Task type',
                          isDense: true,
                        ),
                        items: [
                          for (final t in MissionTaskType.values)
                            DropdownMenuItem<MissionTaskType>(
                              value: t,
                              enabled: t.enabled,
                              child: Text(
                                t.enabled ? t.label : '${t.label} (Coming soon)',
                                style: t.enabled
                                    ? null
                                    : TextStyle(color: cs.onSurfaceVariant),
                              ),
                            ),
                        ],
                        onChanged: (val) {
                          if (val != null && val.enabled) {
                            setState(() => _taskType = val);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _initialCenter(field),
                    initialZoom: 16,
                    onTap: (pos, latLng) => _onMapTap(pos, latLng, field),
                  ),
                  children: [
                    OfflineMapService.instance.buildOsmTileLayer(),
                    if (fieldLatLngs.length >= 3)
                      PolygonLayer(
                        polygons: [
                          Polygon(
                            points: fieldLatLngs,
                            color: cs.secondary.withValues(alpha: 0.3),
                            borderColor: cs.primary,
                            borderStrokeWidth: 2,
                          ),
                        ],
                      ),
                    if (wpLatLngs.length >= 2)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: wpLatLngs,
                            color: cs.primary,
                            strokeWidth: 3,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        for (var i = 0; i < wpLatLngs.length; i++)
                          Marker(
                            point: wpLatLngs[i],
                            width: 28,
                            height: 28,
                            child: GestureDetector(
                              onPanUpdate: (d) => _dragWaypoint(i, d, field),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cs.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cs.onPrimary,
                                    width: 1.5,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    color: cs.onPrimary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    SimpleAttributionLayer(
                      builder: (_) => const Text('© OpenStreetMap contributors'),
                    ),
                  ],
                ),
                Positioned(
                  top: 10,
                  right: 12,
                  child: FilledButton.tonalIcon(
                    onPressed: _generating
                        ? null
                        : () => _openGenerateRowsDialog(field),
                    icon: _generating
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.view_stream_outlined),
                    label: const Text('Generate rows'),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surface,
                border: Border(top: BorderSide(color: cs.secondary)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_waypoints.length}/${RobotConstants.maxMissionWaypoints} pts • '
                        '${totalMeters >= 1000 ? '${(totalMeters / 1000).toStringAsFixed(2)} km' : '${totalMeters.toStringAsFixed(0)} m'}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        'Est. ${_formatDuration(eta)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: widget.missionId == null
                        ? 'Save mission'
                        : 'Update mission',
                    loading: _saving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

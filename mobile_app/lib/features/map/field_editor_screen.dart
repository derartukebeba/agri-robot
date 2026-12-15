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

class FieldEditorScreen extends ConsumerStatefulWidget {
  const FieldEditorScreen({
    super.key,
    this.fieldId,
  });

  final int? fieldId;

  @override
  ConsumerState<FieldEditorScreen> createState() => _FieldEditorScreenState();
}

class _FieldEditorScreenState extends ConsumerState<FieldEditorScreen> {
  final _nameCtrl = TextEditingController();
  final _mapController = MapController();

  final List<GeoPoint> _points = [];
  bool _closed = false;
  bool _saving = false;
  bool _hydrated = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _hydrateIfNeeded(List<FieldModel> fields) {
    if (_hydrated || widget.fieldId == null) return;
    final match = fields.where((f) => f.id == widget.fieldId).firstOrNull;
    if (match == null) return;
    _hydrated = true;
    _nameCtrl.text = match.name;
    _points
      ..clear()
      ..addAll(match.boundary);
    _closed = _points.length >= 3;
  }

  LatLng _initialCenter() {
    if (_points.isNotEmpty) {
      final c = GeoUtils.centroid(_points)!;
      return LatLng(c.lat, c.lon);
    }
    return const LatLng(
      RobotConstants.defaultCenterLat,
      RobotConstants.defaultCenterLon,
    );
  }

  void _onTapMap(TapPosition _, LatLng latLng) {
    if (_closed) return;
    setState(() {
      _points.add(GeoPoint(latLng.latitude, latLng.longitude));
    });
  }

  void _undo() {
    if (_points.isEmpty) return;
    setState(() {
      _points.removeLast();
      if (_points.length < 3) _closed = false;
    });
  }

  void _clear() {
    setState(() {
      _points.clear();
      _closed = false;
    });
  }

  void _closeShape() {
    if (_points.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 3 points to close shape.')),
      );
      return;
    }
    setState(() => _closed = true);
  }

  void _dragVertex(int index, DragUpdateDetails details) {
    final camera = _mapController.camera;
    final currentLatLng = LatLng(_points[index].lat, _points[index].lon);
    final px = camera.projectAtZoom(currentLatLng, camera.zoom);
    final moved = camera.unprojectAtZoom(px + details.delta, camera.zoom);
    setState(() {
      _points[index] = GeoPoint(moved.latitude, moved.longitude);
    });
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a field name.')),
      );
      return;
    }
    if (_points.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Draw at least 3 boundary points.')),
      );
      return;
    }
    if (GeoUtils.hasSelfIntersection(_points)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Field boundary lines intersect. Drag points to fix the shape.',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    final payload = _points.map((p) => p.toList()).toList();
    try {
      final api = ref.read(apiProvider);
      if (widget.fieldId == null) {
        await api.createField(name: name, boundary: payload);
      } else {
        await api.updateField(widget.fieldId!, name: name, boundary: payload);
      }
      ref.invalidate(fieldsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.fieldId == null ? 'Field saved' : 'Field updated',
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fields = ref.watch(fieldsProvider).valueOrNull ?? const <FieldModel>[];
    _hydrateIfNeeded(fields);

    final latLngs = _points.map((p) => LatLng(p.lat, p.lon)).toList();
    final hasSelfX = _points.length >= 4 && GeoUtils.hasSelfIntersection(_points);
    final areaM2 = GeoUtils.polygonAreaSquareMeters(_points);
    final areaHa = GeoUtils.polygonAreaHectares(_points);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fieldId == null ? 'Draw Field' : 'Edit Field'),
        actions: [
          IconButton(
            tooltip: 'Undo point',
            onPressed: _points.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo),
          ),
          IconButton(
            tooltip: 'Clear points',
            onPressed: _points.isEmpty ? null : _clear,
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: AppTextField(
              controller: _nameCtrl,
              label: 'Field name',
              icon: Icons.landscape_outlined,
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _initialCenter(),
                    initialZoom: 16,
                    onTap: _onTapMap,
                  ),
                  children: [
                    OfflineMapService.instance.buildOsmTileLayer(),
                    if (latLngs.length >= 3 && (_closed || latLngs.length >= 3))
                      PolygonLayer(
                        polygons: [
                          Polygon(
                            points: latLngs,
                            color: (hasSelfX ? cs.error : cs.secondary)
                                .withValues(alpha: 0.38),
                            borderColor: hasSelfX ? cs.error : cs.primary,
                            borderStrokeWidth: 2.5,
                          ),
                        ],
                      ),
                    if (!_closed && latLngs.length >= 2)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: latLngs,
                            color: hasSelfX ? cs.error : cs.primary,
                            strokeWidth: 2.5,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        for (var i = 0; i < latLngs.length; i++)
                          Marker(
                            point: latLngs[i],
                            width: 30,
                            height: 30,
                            child: GestureDetector(
                              onPanUpdate: (d) => _dragVertex(i, d),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: cs.primary,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: cs.onPrimary,
                                    width: 2,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${i + 1}',
                                  style: TextStyle(
                                    color: cs.onPrimary,
                                    fontSize: 11,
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
                  left: 12,
                  right: 12,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              hasSelfX
                                  ? 'Invalid polygon: lines cross each other'
                                  : _closed
                                      ? 'Drag markers to adjust boundary'
                                      : 'Tap map to add points (${_points.length}), drag to adjust',
                              style: TextStyle(
                                color: hasSelfX ? cs.error : cs.onSurface,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          if (!_closed && _points.length >= 3)
                            TextButton(
                              onPressed: _closeShape,
                              child: const Text('Close shape'),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(16),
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
                        'Area: ${areaM2.toStringAsFixed(1)} m² '
                        '(${areaHa.toStringAsFixed(2)} ha)',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        '${_points.length} vertices',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: widget.fieldId == null ? 'Save field' : 'Update field',
                    loading: _saving,
                    onPressed: hasSelfX ? null : _save,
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

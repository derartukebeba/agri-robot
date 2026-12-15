import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/robot_constants.dart';
import '../../../core/geo/geo_utils.dart';
import '../../../core/map/offline_map_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/primary_button.dart';
import '../../map/models/field_model.dart';

class MapTargetPickerScreen extends StatefulWidget {
  const MapTargetPickerScreen({
    super.key,
    required this.fields,
    this.robotLat,
    this.robotLon,
    this.initialLat,
    this.initialLon,
  });

  final List<FieldModel> fields;
  final double? robotLat;
  final double? robotLon;
  final double? initialLat;
  final double? initialLon;

  @override
  State<MapTargetPickerScreen> createState() => _MapTargetPickerScreenState();
}

class _MapTargetPickerScreenState extends State<MapTargetPickerScreen> {
  GeoPoint? _picked;

  @override
  void initState() {
    super.initState();
    if (widget.initialLat != null && widget.initialLon != null) {
      _picked = GeoPoint(widget.initialLat!, widget.initialLon!);
    }
  }

  LatLng _initialCenter() {
    if (_picked != null) return LatLng(_picked!.lat, _picked!.lon);
    if (widget.robotLat != null && widget.robotLon != null) {
      return LatLng(widget.robotLat!, widget.robotLon!);
    }
    if (widget.fields.isNotEmpty && widget.fields.first.boundary.isNotEmpty) {
      final c = GeoUtils.centroid(widget.fields.first.boundary)!;
      return LatLng(c.lat, c.lon);
    }
    return const LatLng(
      RobotConstants.defaultCenterLat,
      RobotConstants.defaultCenterLon,
    );
  }

  String? _warningForPoint(GeoPoint pt) {
    final warnings = <String>[];
    if (widget.robotLat != null && widget.robotLon != null) {
      final distMeters = GeoUtils.distanceMeters(
        GeoPoint(widget.robotLat!, widget.robotLon!),
        pt,
      );
      if (distMeters > RobotConstants.goToDistanceWarningMeters) {
        warnings.add(
          'Point is ${(distMeters / 1000).toStringAsFixed(2)} km from the robot (> 2 km).',
        );
      }
    }
    if (widget.fields.isNotEmpty) {
      final insideAny = widget.fields
          .any((f) => GeoUtils.isPointInPolygon(pt, f.boundary));
      if (!insideAny) {
        warnings.add('Point is outside all mapped fields.');
      }
    }
    return warnings.isEmpty ? null : warnings.join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final warning = _picked != null ? _warningForPoint(_picked!) : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Pick Target Location')),
      body: Stack(
        children: [
          FlutterMap(
            options: MapOptions(
              initialCenter: _initialCenter(),
              initialZoom: 16,
              onTap: (_, latLng) {
                setState(() {
                  _picked = GeoPoint(latLng.latitude, latLng.longitude);
                });
              },
            ),
            children: [
              OfflineMapService.instance.buildOsmTileLayer(),
              PolygonLayer(
                polygons: [
                  for (final f in widget.fields)
                    if (f.boundary.length >= 3)
                      Polygon(
                        points: f.boundary
                            .map((p) => LatLng(p.lat, p.lon))
                            .toList(),
                        color: cs.secondary.withValues(alpha: 0.35),
                        borderColor: cs.primary,
                        borderStrokeWidth: 2,
                      ),
                ],
              ),
              MarkerLayer(
                markers: [
                  if (widget.robotLat != null && widget.robotLon != null)
                    Marker(
                      point: LatLng(widget.robotLat!, widget.robotLon!),
                      width: 36,
                      height: 36,
                      child: Container(
                        decoration: BoxDecoration(
                          color: cs.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.onPrimary, width: 2),
                        ),
                        child: Icon(
                          Icons.precision_manufacturing,
                          color: cs.onPrimary,
                          size: 18,
                        ),
                      ),
                    ),
                  if (_picked != null)
                    Marker(
                      point: LatLng(_picked!.lat, _picked!.lon),
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.location_on,
                        color: warning != null ? cs.warning : cs.error,
                        size: 38,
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
            top: 12,
            left: 12,
            right: 12,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _picked == null
                      ? 'Tap anywhere on the map to drop the robot target pin.'
                      : '${_picked!.lat.toStringAsFixed(5)}, '
                          '${_picked!.lon.toStringAsFixed(5)}'
                          '${warning != null ? '\nWarning: $warning' : ''}',
                  style: TextStyle(
                    color: warning != null ? cs.error : cs.onSurface,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: PrimaryButton(
              label: 'Confirm target',
              onPressed:
                  _picked == null ? null : () => Navigator.of(context).pop(_picked),
            ),
          ),
        ],
      ),
    );
  }
}

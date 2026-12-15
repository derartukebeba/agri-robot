import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/robot_constants.dart';
import '../../../core/constants/thresholds.dart';
import '../../../core/geo/geo_utils.dart';
import '../../../core/live/live_service.dart';
import '../../../core/map/offline_map_service.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/status_dot.dart';
import '../dashboard/models/device.dart';
import '../dashboard/models/sensor_reading.dart';
import '../robot/models/robot_status.dart';
import 'models/field_model.dart';
import 'models/mission_model.dart';
import 'widgets/animated_robot_marker.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();

  bool _showFields = true;
  bool _showNodes = true;
  bool _showRobots = true;
  bool _showTrack = true;
  bool _showWaypoints = false;

  bool _centeredOnce = false;
  bool _tileErrorsSeen = false;
  bool _locating = false;
  LatLng? _myLocation;

  StreamSubscription<DownloadProgress>? _downloadSub;
  DownloadProgress? _downloadProgress;
  bool _downloadingTiles = false;

  @override
  void dispose() {
    _downloadSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _applyInitialCenterIfReady(
    List<FieldModel> fields,
    List<Device> devices,
    GeoPoint? explicitFocus,
  ) {
    if (explicitFocus != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _mapController.move(
          LatLng(explicitFocus.lat, explicitFocus.lon),
          17,
        );
        ref.read(mapFocusTargetProvider.notifier).state = null;
      });
      _centeredOnce = true;
      return;
    }

    if (_centeredOnce) return;
    LatLng? target;
    if (fields.isNotEmpty && fields.first.boundary.isNotEmpty) {
      final c = GeoUtils.centroid(fields.first.boundary)!;
      target = LatLng(c.lat, c.lon);
    } else {
      for (final d in devices) {
        if (d.isSoilNode) {
          if (d.lat != null && d.lon != null) {
            target = LatLng(d.lat!, d.lon!);
            break;
          }
        } else {
          final status = ref.read(robotStatusProvider(d.deviceId)).valueOrNull;
          final lat = status?.lat ?? d.lat;
          final lon = status?.lon ?? d.lon;
          if (lat != null && lon != null) {
            target = LatLng(lat, lon);
            break;
          }
        }
      }
    }

    if (target != null) {
      _centeredOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _mapController.move(target!, 16);
      });
    }
  }

  void _centerOnRobot(List<Device> devices) {
    for (final d in devices.where((d) => !d.isSoilNode)) {
      final status = ref.read(robotStatusProvider(d.deviceId)).valueOrNull;
      final lat = status?.lat ?? d.lat;
      final lon = status?.lon ?? d.lon;
      if (lat != null && lon != null) {
        _mapController.move(LatLng(lat, lon), 17);
        return;
      }
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No robot GPS position available yet.')),
    );
  }

  Future<void> _centerOnMyLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are turned off.')),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location permission was denied.')),
        );
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      final target = LatLng(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() => _myLocation = target);
      _mapController.move(target, 16);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not read your GPS position.')),
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _promptOfflineDownload() async {
    if (!OfflineMapService.instance.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Offline map cache is unavailable on this device.'),
        ),
      );
      return;
    }

    final bounds = _mapController.camera.visibleBounds;
    final estimate = await OfflineMapService.instance.estimateRegion(bounds);
    if (!mounted) return;

    if (estimate.exceedsMaxArea) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Zoom in closer before downloading '
            '(${estimate.areaKm2.toStringAsFixed(1)} km² exceeds '
            '${RobotConstants.maxOfflineAreaKm2.toStringAsFixed(0)} km² limit).',
          ),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Download offline map'),
            content: Text(
              'Download ${estimate.tileCount} tiles (zoom '
              '${RobotConstants.offlineMinZoom}–${RobotConstants.offlineMaxZoom}) '
              'for offline use?\n\nEstimated size: '
              '${estimate.estimatedMegabytes.toStringAsFixed(1)} MB',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Download'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirmed || !mounted) return;

    await _downloadSub?.cancel();
    setState(() {
      _downloadingTiles = true;
      _downloadProgress = null;
    });

    final stream = OfflineMapService.instance.startDownload(bounds);
    _downloadSub = stream.listen(
      (progress) {
        if (!mounted) return;
        setState(() => _downloadProgress = progress);
      },
      onDone: () {
        if (!mounted) return;
        setState(() => _downloadingTiles = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Offline map tiles saved.')),
        );
      },
      onError: (_) {
        if (!mounted) return;
        setState(() => _downloadingTiles = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Offline tile download failed.')),
        );
      },
    );
  }

  void _showDeviceSheet(Device device, RobotStatus? status, SensorReading? reading) {
    final cs = Theme.of(context).colorScheme;
    final online = status?.online ?? device.online;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusDot(online: online, size: 12),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    device.name,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Chip(
                  label: Text(online ? 'Online' : 'Offline'),
                  backgroundColor: (online ? cs.success : cs.onSurfaceVariant)
                      .withValues(alpha: 0.14),
                ),
              ],
            ),
            if (device.fieldName != null) ...[
              const SizedBox(height: 4),
              Text(
                device.fieldName!,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 12),
            if (!device.isSoilNode && status != null) ...[
              Text('Mode: ${status.mode.label} • Battery: ${Formatters.number(status.battery)}%'),
              if (status.currentTask != null && status.currentTask!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Task: ${status.currentTask}'),
                ),
            ] else if (device.isSoilNode && reading != null) ...[
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: [
                  Text('Moisture: ${Formatters.number(reading.moisture)}%'),
                  Text('pH: ${Formatters.number(reading.ph)}'),
                  Text('Temp: ${Formatters.number(reading.temp)}°C'),
                  Text('Humidity: ${Formatters.number(reading.humidity)}%'),
                  Text('Battery: ${Formatters.number(reading.battery)}V'),
                ],
              ),
            ] else
              const Text('No recent telemetry recorded.'),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      context.push('/device/${device.deviceId}');
                    },
                    child: const Text('Details'),
                  ),
                ),
                if (!device.isSoilNode) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        context.push('/robot/${device.deviceId}');
                      },
                      child: const Text('Control'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openLayersSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwitchListTile(
              title: const Text('Field boundaries'),
              value: _showFields,
              onChanged: (v) {
                setState(() => _showFields = v);
                setSheetState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Soil nodes'),
              value: _showNodes,
              onChanged: (v) {
                setState(() => _showNodes = v);
                setSheetState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Robots'),
              value: _showRobots,
              onChanged: (v) {
                setState(() => _showRobots = v);
                setSheetState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('24h robot track'),
              value: _showTrack,
              onChanged: (v) {
                setState(() => _showTrack = v);
                setSheetState(() {});
              },
            ),
            SwitchListTile(
              title: const Text('Mission waypoints'),
              value: _showWaypoints,
              onChanged: (v) {
                setState(() => _showWaypoints = v);
                setSheetState(() {});
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Color _soilMarkerColor(
    ColorScheme cs,
    Device node,
    SensorReading? reading,
  ) {
    if (!node.online || reading?.moisture == null) {
      return cs.onSurfaceVariant;
    }
    final status = SensorThresholds.evaluateStatus('moisture', reading!.moisture);
    switch (status) {
      case SensorStatus.critical:
        return cs.error;
      case SensorStatus.warning:
        return cs.warning;
      case SensorStatus.normal:
        return cs.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fields = ref.watch(fieldsProvider).valueOrNull ?? const <FieldModel>[];
    final devices = ref.watch(devicesProvider).valueOrNull ?? const <Device>[];
    final missions =
        ref.watch(missionsProvider).valueOrNull ?? const <MissionModel>[];
    final focusTarget = ref.watch(mapFocusTargetProvider);
    final liveConn = ref.watch(connectionStateProvider).valueOrNull ??
        ref.read(liveServiceProvider).currentState;

    _applyInitialCenterIfReady(fields, devices, focusTarget);

    final robots = devices.where((d) => !d.isSoilNode).toList();
    final soilNodes = devices.where((d) => d.isSoilNode).toList();
    final soilReadings = <String, SensorReading?>{
      for (final node in soilNodes)
        node.deviceId: ref.watch(latestProvider(node.deviceId)).valueOrNull,
    };
    final robotStatuses = <String, RobotStatus?>{
      for (final robot in robots)
        robot.deviceId: ref.watch(robotStatusProvider(robot.deviceId)).valueOrNull,
    };
    final primaryRobotId = robots.isNotEmpty ? robots.first.deviceId : null;
    final trackAsync = _showTrack && primaryRobotId != null
        ? ref.watch(robotTrackProvider((deviceId: primaryRobotId, range: '24h')))
        : const AsyncValue<List<TrackPoint>>.data([]);
    final trackPoints = (trackAsync.valueOrNull ?? const <TrackPoint>[])
        .map((t) => LatLng(t.lat, t.lon))
        .toList();

    final isOfflineMap =
        liveConn == LiveConnectionState.offline || _tileErrorsSeen;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Field Map'),
        actions: [
          IconButton(
            tooltip: 'Layers',
            onPressed: _openLayersSheet,
            icon: const Icon(Icons.layers_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: 'Tools',
            onSelected: (value) {
              if (value == 'fields') context.push('/fields');
              if (value == 'missions') context.push('/missions');
              if (value == 'operations') context.push('/operations');
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'fields', child: Text('Manage fields')),
              PopupMenuItem(value: 'missions', child: Text('Manage missions')),
              PopupMenuItem(value: 'operations', child: Text('Operation log')),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: const MapOptions(
              initialCenter: LatLng(
                RobotConstants.defaultCenterLat,
                RobotConstants.defaultCenterLon,
              ),
              initialZoom: 15,
            ),
            children: [
              OfflineMapService.instance.buildOsmTileLayer(
                errorTileCallback: (_, __, ___) {
                  if (!_tileErrorsSeen && mounted) {
                    setState(() => _tileErrorsSeen = true);
                  }
                },
              ),
              if (_showFields && fields.isNotEmpty)
                PolygonLayer(
                  polygons: [
                    for (final f in fields)
                      if (f.boundary.length >= 3)
                        Polygon(
                          points: f.boundary
                              .map((p) => LatLng(p.lat, p.lon))
                              .toList(),
                          color: cs.secondary.withValues(alpha: 0.35),
                          borderColor: cs.primary,
                          borderStrokeWidth: 2,
                          label: f.name,
                        ),
                  ],
                ),
              if (_showTrack && trackPoints.length >= 2)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: trackPoints,
                      color: cs.primary.withValues(alpha: 0.75),
                      strokeWidth: 3.5,
                    ),
                  ],
                ),
              if (_showWaypoints && missions.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    for (final m in missions)
                      if (m.waypoints.length >= 2)
                        Polyline(
                          points: m.waypoints
                              .map((p) => LatLng(p.lat, p.lon))
                              .toList(),
                          color: cs.warning,
                          strokeWidth: 2.5,
                          pattern: const StrokePattern.dotted(),
                        ),
                  ],
                ),
              if (_showNodes)
                MarkerLayer(
                  markers: [
                    for (final node in soilNodes)
                      if (node.lat != null && node.lon != null)
                        Marker(
                          point: LatLng(node.lat!, node.lon!),
                          width: 34,
                          height: 34,
                          child: GestureDetector(
                            onTap: () => _showDeviceSheet(
                              node,
                              null,
                              soilReadings[node.deviceId],
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: _soilMarkerColor(
                                  cs,
                                  node,
                                  soilReadings[node.deviceId],
                                ),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: cs.onPrimary,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                Icons.sensors,
                                size: 16,
                                color: cs.onPrimary,
                              ),
                            ),
                          ),
                        ),
                    if (_myLocation != null)
                      Marker(
                        point: _myLocation!,
                        width: 22,
                        height: 22,
                        child: Container(
                          decoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: cs.onPrimary, width: 3),
                          ),
                        ),
                      ),
                  ],
                ),
              if (_showRobots)
                for (final robot in robots)
                  if ((robotStatuses[robot.deviceId]?.lat ?? robot.lat) != null &&
                      (robotStatuses[robot.deviceId]?.lon ?? robot.lon) != null)
                    AnimatedRobotMarker(
                      key: ValueKey('robot-marker-${robot.deviceId}'),
                      targetPosition: LatLng(
                        robotStatuses[robot.deviceId]?.lat ?? robot.lat!,
                        robotStatuses[robot.deviceId]?.lon ?? robot.lon!,
                      ),
                      online:
                          robotStatuses[robot.deviceId]?.online ?? robot.online,
                      headingDegrees: robotStatuses[robot.deviceId]?.heading,
                      name: robot.name,
                      onTap: () => _showDeviceSheet(
                        robot,
                        robotStatuses[robot.deviceId],
                        null,
                      ),
                    ),
              SimpleAttributionLayer(
                builder: (_) => const Text('© OpenStreetMap contributors'),
              ),
            ],
          ),
          if (isOfflineMap)
            Positioned(
              top: 12,
              left: 12,
              child: Chip(
                avatar: Icon(Icons.cloud_off, size: 16, color: cs.warning),
                label: const Text('Offline map'),
                backgroundColor: cs.surface,
              ),
            ),
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                FloatingActionButton.small(
                  heroTag: 'center-robot',
                  tooltip: 'Center on robot',
                  onPressed: () => _centerOnRobot(devices),
                  child: const Icon(Icons.precision_manufacturing_outlined),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'center-me',
                  tooltip: 'Center on my location',
                  onPressed: _locating ? null : _centerOnMyLocation,
                  child: _locating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
                const SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'offline-download',
                  tooltip: 'Download offline area',
                  onPressed: _downloadingTiles ? null : _promptOfflineDownload,
                  child: const Icon(Icons.download_for_offline_outlined),
                ),
              ],
            ),
          ),
          if (_downloadingTiles)
            Positioned(
              left: 12,
              right: 12,
              bottom: 24,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _downloadProgress == null
                                  ? 'Preparing offline map...'
                                  : 'Downloading offline map (${_downloadProgress!.percentageProgress.toStringAsFixed(0)}%)',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              OfflineMapService.instance.cancelDownload();
                              setState(() => _downloadingTiles = false);
                            },
                            child: const Text('Cancel'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: _downloadProgress == null
                            ? null
                            : (_downloadProgress!.percentageProgress / 100.0)
                                .clamp(0.0, 1.0),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Positioned(
              left: 12,
              bottom: 24,
              child: FilledButton.tonalIcon(
                onPressed: _promptOfflineDownload,
                icon: const Icon(Icons.download_outlined),
                label: const Text('Download this area for offline use'),
              ),
            ),
        ],
      ),
    );
  }
}

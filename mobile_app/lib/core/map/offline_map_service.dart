import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_tile_caching/flutter_map_tile_caching.dart';
import '../constants/robot_constants.dart';
import '../geo/geo_utils.dart';

class OfflineTileEstimate {
  const OfflineTileEstimate({
    required this.tileCount,
    required this.estimatedMegabytes,
    required this.areaKm2,
    required this.exceedsMaxArea,
  });

  final int tileCount;
  final double estimatedMegabytes;
  final double areaKm2;
  final bool exceedsMaxArea;
}

class OfflineMapService {
  OfflineMapService._();

  static final OfflineMapService instance = OfflineMapService._();

  static const String osmUrlTemplate =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  static const String userAgentPackage = 'com.agrirobot.app';
  static const double _approxTileKb = 18.0;

  bool _initialized = false;
  TileProvider? _cachedProvider;

  bool get isReady => _initialized;

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;
    try {
      await FMTCObjectBoxBackend().initialise();
      const store = FMTCStore(RobotConstants.offlineTileStoreName);
      if (!await store.manage.ready) {
        await store.manage.create();
      }
      _cachedProvider = FMTCTileProvider(
        stores: const {
          RobotConstants.offlineTileStoreName:
              BrowseStoreStrategy.readUpdateCreate,
        },
        loadingStrategy: BrowseLoadingStrategy.cacheFirst,
      );
      _initialized = true;
    } catch (e) {
      debugPrint('FMTC init skipped/failed: $e');
      _initialized = false;
    }
  }

  TileProvider get tileProvider {
    if (_initialized && _cachedProvider != null) {
      return _cachedProvider!;
    }
    return NetworkTileProvider();
  }

  TileLayer buildOsmTileLayer({
    void Function(TileImage, Object, StackTrace?)? errorTileCallback,
  }) {
    return TileLayer(
      urlTemplate: osmUrlTemplate,
      userAgentPackageName: userAgentPackage,
      tileProvider: tileProvider,
      maxZoom: 19,
      errorTileCallback: errorTileCallback,
    );
  }

  DownloadableRegion<RectangleRegion> buildRegion(LatLngBounds bounds) {
    return RectangleRegion(bounds).toDownloadable(
      minZoom: RobotConstants.offlineMinZoom,
      maxZoom: RobotConstants.offlineMaxZoom,
      options: TileLayer(
        urlTemplate: osmUrlTemplate,
        userAgentPackageName: userAgentPackage,
      ),
    );
  }

  Future<OfflineTileEstimate> estimateRegion(LatLngBounds bounds) async {
    final areaKm2 = GeoUtils.boundingBoxAreaKm2(
      minLat: bounds.south,
      maxLat: bounds.north,
      minLon: bounds.west,
      maxLon: bounds.east,
    );
    final exceedsMaxArea = areaKm2 > RobotConstants.maxOfflineAreaKm2;
    if (!_initialized) {
      return OfflineTileEstimate(
        tileCount: 0,
        estimatedMegabytes: 0,
        areaKm2: areaKm2,
        exceedsMaxArea: exceedsMaxArea,
      );
    }
    final region = buildRegion(bounds);
    final tiles =
        await const FMTCStore(RobotConstants.offlineTileStoreName)
            .download
            .countTiles(region);
    final estMb = (tiles * _approxTileKb) / 1024.0;
    return OfflineTileEstimate(
      tileCount: tiles,
      estimatedMegabytes: estMb,
      areaKm2: areaKm2,
      exceedsMaxArea: exceedsMaxArea,
    );
  }

  Stream<DownloadProgress> startDownload(LatLngBounds bounds) {
    final region = buildRegion(bounds);
    return const FMTCStore(RobotConstants.offlineTileStoreName)
        .download
        .startForeground(
          region: region,
          parallelThreads: 3,
          skipExistingTiles: true,
          rateLimit: 20,
        )
        .downloadProgress;
  }

  Future<void> cancelDownload() async {
    if (!_initialized) return;
    await const FMTCStore(RobotConstants.offlineTileStoreName)
        .download
        .cancel();
  }
}

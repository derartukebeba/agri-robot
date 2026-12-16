import 'package:intl/intl.dart';
import '../../../core/utils/addis_time_utils.dart';
import '../models/operation_details.dart';
import '../models/operation_log_model.dart';

class OperationsCsvExporter {
  OperationsCsvExporter._();

  static String toCsv(List<OperationLogModel> items) {
    final buffer = StringBuffer();
    buffer.writeln(
      'time,robot,type,lat,lon,readings_count,seed_type,seed_count,'
      'spacing_cm,depth_mm,hopper_level_pct,weeds_detected,weeds_removed,'
      'method,avg_confidence,liquid,volume_ml,zone_id,trigger',
    );

    for (final op in items) {
      final local = AddisTimeUtils.toAddisWallClock(op.ts);
      final tsStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(local);

      var readingsCount = '';
      var seedType = '';
      var seedCount = '';
      var spacingCm = '';
      var depthMm = '';
      var hopperPct = '';
      var weedsDetected = '';
      var weedsRemoved = '';
      var method = '';
      var confidence = '';
      var liquid = '';
      var volumeMl = '';
      var zoneId = '';
      var trigger = '';

      switch (op.typedDetails) {
        case MonitorDetails d:
          readingsCount = d.readingsCount?.toString() ?? '';
        case SeedDetails d:
          seedType = d.seedType ?? '';
          seedCount = d.count?.toString() ?? '';
          spacingCm = d.spacingCm?.toString() ?? '';
          depthMm = d.depthMm?.toString() ?? '';
          hopperPct = d.hopperLevelPct?.toString() ?? '';
        case WeedDetails d:
          weedsDetected = d.weedsDetected?.toString() ?? '';
          weedsRemoved = d.weedsRemoved?.toString() ?? '';
          method = d.method ?? '';
          confidence = d.avgConfidence?.toString() ?? '';
        case SprayDetails d:
          liquid = d.liquid ?? '';
          volumeMl = d.volumeMl?.toString() ?? '';
          zoneId = d.zoneId ?? '';
          trigger = d.trigger ?? '';
        case UnknownDetails():
          break;
      }

      final row = [
        tsStr,
        op.deviceId,
        op.type.apiValue,
        op.lat?.toStringAsFixed(6) ?? '',
        op.lon?.toStringAsFixed(6) ?? '',
        readingsCount,
        seedType,
        seedCount,
        spacingCm,
        depthMm,
        hopperPct,
        weedsDetected,
        weedsRemoved,
        method,
        confidence,
        liquid,
        volumeMl,
        zoneId,
        trigger,
      ].map(_escapeCsv).join(',');

      buffer.writeln(row);
    }
    return buffer.toString();
  }

  static String _escapeCsv(String value) {
    if (value.contains(',') || value.contains('"') || value.contains('\n')) {
      return '"${value.replaceAll('"', '""')}"';
    }
    return value;
  }
}

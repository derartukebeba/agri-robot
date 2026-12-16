import 'operation_details.dart';
import 'operation_log_model.dart';

class OperationSummary {
  const OperationSummary({
    this.monitorRuns = 0,
    this.seedCount = 0,
    this.seedAreaM2 = 0.0,
    this.weedsDetected = 0,
    this.weedsRemoved = 0,
    this.sprayMlByLiquid = const {},
  });

  final int monitorRuns;
  final int seedCount;
  final double seedAreaM2;
  final int weedsDetected;
  final int weedsRemoved;
  final Map<String, double> sprayMlByLiquid;

  double get totalSprayLiters =>
      sprayMlByLiquid.values.fold<double>(0.0, (a, b) => a + b) / 1000.0;

  OperationSummary applyLiveOperation(OperationLogModel op) {
    switch (op.typedDetails) {
      case MonitorDetails():
        return OperationSummary(
          monitorRuns: monitorRuns + 1,
          seedCount: seedCount,
          seedAreaM2: seedAreaM2,
          weedsDetected: weedsDetected,
          weedsRemoved: weedsRemoved,
          sprayMlByLiquid: sprayMlByLiquid,
        );
      case SeedDetails(:final count):
        return OperationSummary(
          monitorRuns: monitorRuns,
          seedCount: seedCount + (count ?? 0),
          seedAreaM2: seedAreaM2,
          weedsDetected: weedsDetected,
          weedsRemoved: weedsRemoved,
          sprayMlByLiquid: sprayMlByLiquid,
        );
      case WeedDetails(:final weedsDetected, :final weedsRemoved):
        return OperationSummary(
          monitorRuns: monitorRuns,
          seedCount: seedCount,
          seedAreaM2: seedAreaM2,
          weedsDetected: this.weedsDetected + (weedsDetected ?? 0),
          weedsRemoved: this.weedsRemoved + (weedsRemoved ?? 0),
          sprayMlByLiquid: sprayMlByLiquid,
        );
      case SprayDetails(:final liquid, :final volumeMl):
        final updated = Map<String, double>.from(sprayMlByLiquid);
        final key = liquid ?? 'other';
        updated[key] = (updated[key] ?? 0.0) + (volumeMl ?? 0.0);
        return OperationSummary(
          monitorRuns: monitorRuns,
          seedCount: seedCount,
          seedAreaM2: seedAreaM2,
          weedsDetected: weedsDetected,
          weedsRemoved: weedsRemoved,
          sprayMlByLiquid: updated,
        );
      case UnknownDetails():
        return this;
    }
  }

  factory OperationSummary.fromJson(Map<String, dynamic> json) {
    final monitor = json['monitor'] as Map? ?? const {};
    final seed = json['seed'] as Map? ?? const {};
    final weed = json['weed'] as Map? ?? const {};
    final spray = json['spray'] as Map? ?? const {};
    final rawByLiquid = spray['volume_ml_by_liquid'] as Map? ?? const {};
    final parsedLiquids = <String, double>{};
    for (final entry in rawByLiquid.entries) {
      final val = entry.value;
      if (val is num) {
        parsedLiquids[entry.key.toString()] = val.toDouble();
      }
    }
    return OperationSummary(
      monitorRuns: (monitor['runs'] as num?)?.toInt() ?? 0,
      seedCount: (seed['count'] as num?)?.toInt() ?? 0,
      seedAreaM2: (seed['area_m2'] as num?)?.toDouble() ?? 0.0,
      weedsDetected: (weed['detected'] as num?)?.toInt() ?? 0,
      weedsRemoved: (weed['removed'] as num?)?.toInt() ?? 0,
      sprayMlByLiquid: parsedLiquids,
    );
  }
}

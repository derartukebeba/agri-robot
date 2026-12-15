import '../models/series_point.dart';

class SeriesStats {
  const SeriesStats({
    required this.min,
    required this.avg,
    required this.max,
  });

  final double min;
  final double avg;
  final double max;

  static SeriesStats? fromPoints(List<SeriesPoint> points) {
    if (points.isEmpty) return null;
    var minVal = points.first.value;
    var maxVal = points.first.value;
    var sum = 0.0;
    for (final point in points) {
      if (point.value < minVal) minVal = point.value;
      if (point.value > maxVal) maxVal = point.value;
      sum += point.value;
    }
    return SeriesStats(
      min: minVal,
      avg: sum / points.length,
      max: maxVal,
    );
  }
}

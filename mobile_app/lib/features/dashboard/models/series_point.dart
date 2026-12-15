class SeriesPoint {
  const SeriesPoint({
    required this.time,
    required this.value,
  });

  final DateTime time;
  final double value;

  factory SeriesPoint.fromJson(Map<String, dynamic> json) {
    return SeriesPoint(
      time: DateTime.parse(json['t'] as String),
      value: (json['v'] as num).toDouble(),
    );
  }
}

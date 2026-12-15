class SensorReading {
  const SensorReading({
    this.moisture,
    this.ph,
    this.temp,
    this.humidity,
    this.n,
    this.p,
    this.k,
    this.battery,
  });

  final double? moisture;
  final double? ph;
  final double? temp;
  final double? humidity;
  final double? n;
  final double? p;
  final double? k;
  final double? battery;

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      moisture: (json['moisture'] as num?)?.toDouble(),
      ph: (json['ph'] as num?)?.toDouble(),
      temp: (json['temp'] as num?)?.toDouble(),
      humidity: (json['humidity'] as num?)?.toDouble(),
      n: (json['n'] as num?)?.toDouble(),
      p: (json['p'] as num?)?.toDouble(),
      k: (json['k'] as num?)?.toDouble(),
      battery: (json['battery'] as num?)?.toDouble(),
    );
  }

  SensorReading mergeFromJson(Map<String, dynamic> json) {
    return SensorReading(
      moisture: (json['moisture'] as num?)?.toDouble() ?? moisture,
      ph: (json['ph'] as num?)?.toDouble() ?? ph,
      temp: (json['temp'] as num?)?.toDouble() ?? temp,
      humidity: (json['humidity'] as num?)?.toDouble() ?? humidity,
      n: (json['n'] as num?)?.toDouble() ?? n,
      p: (json['p'] as num?)?.toDouble() ?? p,
      k: (json['k'] as num?)?.toDouble() ?? k,
      battery: (json['battery'] as num?)?.toDouble() ?? battery,
    );
  }

  double? valueFor(String metric) {
    switch (metric) {
      case 'moisture':
        return moisture;
      case 'ph':
        return ph;
      case 'temp':
        return temp;
      case 'humidity':
        return humidity;
      case 'n':
        return n;
      case 'p':
        return p;
      case 'k':
        return k;
      case 'battery':
        return battery;
      default:
        return null;
    }
  }
}

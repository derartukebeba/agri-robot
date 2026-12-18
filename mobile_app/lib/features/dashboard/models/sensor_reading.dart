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

  static double? _finiteDouble(dynamic raw) {
    if (raw is! num) return null;
    final val = raw.toDouble();
    if (val.isNaN || val.isInfinite) return null;
    return val;
  }

  bool get hasAnyValidValue =>
      moisture != null ||
      ph != null ||
      temp != null ||
      humidity != null ||
      n != null ||
      p != null ||
      k != null ||
      battery != null;

  factory SensorReading.fromJson(Map<String, dynamic> json) {
    return SensorReading(
      moisture: _finiteDouble(json['moisture']),
      ph: _finiteDouble(json['ph']),
      temp: _finiteDouble(json['temp']),
      humidity: _finiteDouble(json['humidity']),
      n: _finiteDouble(json['n']),
      p: _finiteDouble(json['p']),
      k: _finiteDouble(json['k']),
      battery: _finiteDouble(json['battery']),
    );
  }

  Map<String, dynamic> toJson() => {
        if (moisture != null) 'moisture': moisture,
        if (ph != null) 'ph': ph,
        if (temp != null) 'temp': temp,
        if (humidity != null) 'humidity': humidity,
        if (n != null) 'n': n,
        if (p != null) 'p': p,
        if (k != null) 'k': k,
        if (battery != null) 'battery': battery,
      };

  SensorReading mergeFromJson(Map<String, dynamic> json) {
    return SensorReading(
      moisture: _finiteDouble(json['moisture']) ?? moisture,
      ph: _finiteDouble(json['ph']) ?? ph,
      temp: _finiteDouble(json['temp']) ?? temp,
      humidity: _finiteDouble(json['humidity']) ?? humidity,
      n: _finiteDouble(json['n']) ?? n,
      p: _finiteDouble(json['p']) ?? p,
      k: _finiteDouble(json['k']) ?? k,
      battery: _finiteDouble(json['battery']) ?? battery,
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

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other is SensorReading &&
            other.moisture == moisture &&
            other.ph == ph &&
            other.temp == temp &&
            other.humidity == humidity &&
            other.n == n &&
            other.p == p &&
            other.k == k &&
            other.battery == battery);
  }

  @override
  int get hashCode =>
      Object.hash(moisture, ph, temp, humidity, n, p, k, battery);
}

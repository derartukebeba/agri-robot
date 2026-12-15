enum SensorStatus { normal, warning, critical }

class MetricMeta {
  const MetricMeta({
    required this.key,
    required this.label,
    required this.unit,
    required this.minValid,
    required this.maxValid,
  });

  final String key;
  final String label;
  final String unit;
  final double minValid;
  final double maxValid;
}

class SensorThresholds {
  SensorThresholds._();

  static const double moistureLow = 25.0;
  static const double phMin = 5.5;
  static const double phMax = 7.5;
  static const double tempHigh = 35.0;
  static const double batteryLow = 3.5;

  static const List<MetricMeta> allMetrics = [
    MetricMeta(key: 'moisture', label: 'Moisture', unit: '%', minValid: 0, maxValid: 100),
    MetricMeta(key: 'ph', label: 'pH', unit: '', minValid: 0, maxValid: 14),
    MetricMeta(key: 'temp', label: 'Temperature', unit: '°C', minValid: -10, maxValid: 60),
    MetricMeta(key: 'humidity', label: 'Humidity', unit: '%', minValid: 0, maxValid: 100),
    MetricMeta(key: 'n', label: 'Nitrogen (N)', unit: 'mg/kg', minValid: 0, maxValid: 5000),
    MetricMeta(key: 'p', label: 'Phosphorus (P)', unit: 'mg/kg', minValid: 0, maxValid: 5000),
    MetricMeta(key: 'k', label: 'Potassium (K)', unit: 'mg/kg', minValid: 0, maxValid: 5000),
    MetricMeta(key: 'battery', label: 'Battery', unit: 'V', minValid: 0, maxValid: 5),
  ];

  static MetricMeta metaFor(String metric) {
    return allMetrics.firstWhere(
      (m) => m.key == metric,
      orElse: () => MetricMeta(key: metric, label: metric, unit: '', minValid: 0, maxValid: 10000),
    );
  }

  static SensorStatus evaluateStatus(String metric, double? value) {
    if (value == null) return SensorStatus.normal;
    switch (metric) {
      case 'moisture':
        return value < moistureLow ? SensorStatus.critical : SensorStatus.normal;
      case 'ph':
        return (value < phMin || value > phMax) ? SensorStatus.warning : SensorStatus.normal;
      case 'temp':
        return value > tempHigh ? SensorStatus.warning : SensorStatus.normal;
      case 'battery':
        return value < batteryLow ? SensorStatus.critical : SensorStatus.normal;
      default:
        return SensorStatus.normal;
    }
  }
}

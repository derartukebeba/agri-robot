import '../../../core/geo/geo_utils.dart';

class FieldModel {
  const FieldModel({
    required this.id,
    required this.name,
    required this.boundary,
    required this.areaM2,
    this.createdAt,
  });

  final int id;
  final String name;
  final List<GeoPoint> boundary;
  final double areaM2;
  final DateTime? createdAt;

  double get areaHectares => areaM2 / 10000.0;

  factory FieldModel.fromJson(Map<String, dynamic> json) {
    final rawBoundary = (json['boundary'] as List<dynamic>? ?? const []);
    final boundary = rawBoundary
        .whereType<List<dynamic>>()
        .where((pair) => pair.length >= 2)
        .map(GeoPoint.fromList)
        .toList();
    return FieldModel(
      id: (json['id'] as num).toInt(),
      name: (json['name'] ?? '').toString(),
      boundary: boundary,
      areaM2: (json['area_m2'] as num?)?.toDouble() ??
          GeoUtils.polygonAreaSquareMeters(boundary),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'boundary': boundary.map((p) => p.toList()).toList(),
        'area_m2': areaM2,
        if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
      };
}

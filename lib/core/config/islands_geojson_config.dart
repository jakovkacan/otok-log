import 'package:cloud_firestore/cloud_firestore.dart';

/// Model representing the Firestore document at /config/islands_geojson
class IslandsGeoJsonConfig {
  final String filePath;
  final DateTime updatedAt;
  final int version;

  const IslandsGeoJsonConfig({
    required this.filePath,
    required this.updatedAt,
    required this.version,
  });

  factory IslandsGeoJsonConfig.fromFirestore(Map<String, dynamic> data) {
    return IslandsGeoJsonConfig(
      filePath: data['file_path'] as String,
      updatedAt: (data['updated_at'] as Timestamp).toDate(),
      version: data['version'] as int,
    );
  }

  @override
  String toString() =>
      'IslandsGeoJsonConfig(version: $version, filePath: $filePath, updatedAt: $updatedAt)';
}

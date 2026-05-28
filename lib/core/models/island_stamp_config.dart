// lib/models/island_stamp_config.dart
import 'dart:ui';

enum StampIcon {
  lighthouse, castle, church, cave, beach,
  olive, vineyard, anchor, ruins, pine, salt, generic,
}

enum StampShape { circle, rectangle, hexagon }

class IslandStampConfig {
  final int    id;
  final String name;
  final String region;
  final Color  color;
  final StampIcon icon;
  final String notable;    // subtitle / POI name
  final StampShape shape;

  const IslandStampConfig({
    required this.id,
    required this.name,
    required this.region,
    required this.color,
    required this.icon,
    required this.notable,
    required this.shape,
  });

  factory IslandStampConfig.fromJson(Map<String, dynamic> j) {
    // Shape is assigned deterministically from id so it varies without randomness
    final shapes = StampShape.values;
    return IslandStampConfig(
      id:      j['id'] as int,
      name:    j['name'] as String,
      region:  j['region'] as String,
      color:   _hexToColor(j['color'] as String),
      icon:    StampIcon.values.byName(j['icon'] as String),
      notable: j['notable'] as String,
      shape:   shapes[(j['id'] as int) % shapes.length],
    );
  }

  static Color _hexToColor(String hex) {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  }
}

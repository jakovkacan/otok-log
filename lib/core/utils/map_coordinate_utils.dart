import 'dart:typed_data';

import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';

Point findSouthwestPoint(List<Point> points) {
  if (points.isEmpty) {
    throw ArgumentError("Input list cannot be empty");
  }

  if (points.first.coordinates[0] == null ||
      points.first.coordinates[1] == null) {
    throw ArgumentError("Coordinates cannot be null");
  }

  num minLat = points.first.coordinates[1]!;
  num minLng = points.first.coordinates[0]!;

  for (var point in points) {
    if (point.coordinates[1]! < minLat) {
      minLat = point.coordinates[1]!;
    }
    if (point.coordinates[0]! < minLng) {
      minLng = point.coordinates[0]!;
    }
  }
  return Point(coordinates: Position(minLng, minLat));
}

Point findNortheastPoint(List<Point> points) {
  if (points.isEmpty) {
    throw ArgumentError("Input list cannot be empty");
  }

  if (points.first.coordinates[0] == null ||
      points.first.coordinates[1] == null) {
    throw ArgumentError("Coordinates cannot be null");
  }

  num maxLat = points.first.coordinates[1]!;
  num maxLng = points.first.coordinates[0]!;

  for (var point in points) {
    if (point.coordinates[1]! > maxLat) {
      maxLat = point.coordinates[1]!;
    }
    if (point.coordinates[0]! > maxLng) {
      maxLng = point.coordinates[0]!;
    }
  }
  return Point(coordinates: Position(maxLng, maxLat));
}

Float32List parseMapDataString(String? mapDataString) {
  if (mapDataString != null && mapDataString.isNotEmpty) {
    final parts = mapDataString.split(',');
    if (parts.length >= 2) {
      try {
        return Float32List.fromList(
          parts.map((part) => double.parse(part)).toList(),
        );
      } catch (e) {
        throw ("Error parsing mapData string '$mapDataString': $e");
        // Leave parsedMapCoordinates empty or with default values
      }
    }
  }
  return Float32List.fromList([]);
}

Point parseMapDataAsPoint(Float32List mapData) {
  if (mapData.length == 2) {
    return Point(coordinates: Position(mapData[1], mapData[0]));
  } else {
    throw ("Invalid mapData format: $mapData");
  }
}

List<Point> parseMapDataAsPoints(Float32List mapData) {
  final List<Point> points = [];
  for (int i = 0; i < mapData.length; i += 2) {
    if (i + 1 < mapData.length) {
      points.add(Point(coordinates: Position(mapData[i + 1], mapData[i])));
    } else {
      throw ("Invalid mapData format: $mapData");
    }
  }
  return points;
  // return points;
}

Float32List getMapDataAtIndex(Float32List mapData, int index) {
  if (index >= 0 && index < mapData.length ~/ 2) {
    final startIndex = index * 2;
    return Float32List.fromList(mapData.sublist(startIndex, startIndex + 2));
  } else {
    throw ("Invalid index: $index");
  }
}

double getLatitude(Float32List coords, int index) => coords[index * 2];
double getLongitude(Float32List coords, int index) => coords[index * 2 + 1];

/// Builds a flat list of outer-ring points from Polygon/MultiPolygon GeoJSON.
List<Point> geoJsonOuterRingPoints(Map<String, dynamic>? geometry) {
  if (geometry == null) return const <Point>[];

  final type = geometry['type']?.toString();
  final coordinates = geometry['coordinates'];
  final points = <Point>[];

  if (type == 'Polygon' && coordinates is List && coordinates.isNotEmpty) {
    final ring = coordinates.first;
    if (ring is List) {
      points.addAll(_ringToPoints(ring));
    }
  }

  if (type == 'MultiPolygon' && coordinates is List) {
    for (final polygon in coordinates) {
      if (polygon is List && polygon.isNotEmpty) {
        final ring = polygon.first;
        if (ring is List) {
          points.addAll(_ringToPoints(ring));
        }
      }
    }
  }

  return points;
}

/// Returns bounds for Polygon/MultiPolygon GeoJSON, or null if invalid.
CoordinateBounds? coordinateBoundsFromGeoJsonGeometry(
  Map<String, dynamic>? geometry,
) {
  final points = geoJsonOuterRingPoints(geometry);
  if (points.isEmpty) return null;

  return CoordinateBounds(
    southwest: findSouthwestPoint(points),
    northeast: findNortheastPoint(points),
    infiniteBounds: false,
  );
}

List<Point> _ringToPoints(List<dynamic> ring) {
  final points = <Point>[];

  for (final coord in ring) {
    if (coord is List && coord.length >= 2) {
      final lng = (coord[0] as num?)?.toDouble();
      final lat = (coord[1] as num?)?.toDouble();
      if (lng != null && lat != null) {
        points.add(Point(coordinates: Position(lng, lat)));
      }
    }
  }

  return points;
}


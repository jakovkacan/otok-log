import 'dart:convert';

import 'package:otoklog/core/services/geojson/geojson_config_service.dart';

/// Builds a lookup table for island GeoJSON features using the cached content.
///
/// This lets UI code request a single island FeatureCollection by id without
/// re-parsing the entire GeoJSON on every build.
class GeoJsonIslandIndex {
  GeoJsonIslandIndex(this._configService);

  final GeoJsonConfigService _configService;

  Map<String, dynamic>? _featureCollection;
  final Map<String, Map<String, dynamic>> _featureById = {};

  /// Returns a FeatureCollection containing just the requested island feature.
  /// Returns null if the island id cannot be resolved.
  Map<String, dynamic>? featureCollectionForIslandId(String islandId) {
    _ensureIndexed();
    final feature = _featureById[islandId];
    if (feature == null) return null;

    return {
      'type': 'FeatureCollection',
      'features': [feature],
    };
  }

  /// Returns the canonical OSM feature ID (e.g. "relation/2853086") for the
  /// first key that resolves to a known feature. Returns null if none match.
  ///
  /// This is the same ID format stored in the user's visitedIslandIds /
  /// wishlistedIslandIds arrays in Firestore, so always prefer this over a
  /// Firestore document ID when checking or writing visit/wishlist status.
  String? canonicalIdForKeys(Iterable<String> keys) {
    _ensureIndexed();
    for (final key in keys) {
      final trimmed = key.trim();
      if (trimmed.isEmpty) continue;
      final feature = _featureById[trimmed];
      if (feature != null) {
        return _resolveFeatureId(
          feature,
          feature['properties'] as Map<String, dynamic>?,
        );
      }
    }
    return null;
  }

  /// Returns a FeatureCollection containing the first matching island feature
  /// for any of the provided keys. Returns null if none match.
  Map<String, dynamic>? featureCollectionForKeys(Iterable<String> keys) {
    _ensureIndexed();
    for (final key in keys) {
      final trimmed = key.trim();
      if (trimmed.isEmpty) continue;
      final feature = _featureById[trimmed];
      if (feature != null) {
        return {
          'type': 'FeatureCollection',
          'features': [feature],
        };
      }
    }
    return null;
  }

  void _ensureIndexed() {
    if (_featureCollection != null) return;

    final raw = _configService.requireContent();
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return;

    _featureCollection = decoded;
    final features = decoded['features'];
    if (features is! List) return;

    for (final entry in features) {
      if (entry is! Map<String, dynamic>) continue;
      final props = entry['properties'] as Map<String, dynamic>? ?? {};

      final id = _resolveFeatureId(entry, props);
      if (id != null && id.isNotEmpty) {
        _featureById[id] = entry;
      }

      final propId = props['id']?.toString();
      if (propId != null && propId.isNotEmpty) {
        _featureById[propId] = entry;
      }

      final osmId = props['@id']?.toString();
      if (osmId != null && osmId.isNotEmpty) {
        _featureById[osmId] = entry;
      }

      final featureId = entry['id']?.toString();
      if (featureId != null && featureId.isNotEmpty) {
        _featureById[featureId] = entry;
      }

      final name = props['name']?.toString();
      if (name != null && name.isNotEmpty) {
        _featureById[name] = entry;
      }

      final nameEn = props['name:en']?.toString();
      if (nameEn != null && nameEn.isNotEmpty) {
        _featureById[nameEn] = entry;
      }

      final nameIt = props['name:it']?.toString();
      if (nameIt != null && nameIt.isNotEmpty) {
        _featureById[nameIt] = entry;
      }

      final nameLa = props['name:la']?.toString();
      if (nameLa != null && nameLa.isNotEmpty) {
        _featureById[nameLa] = entry;
      }

      final wikiData = props['wikidata']?.toString();
      if (wikiData != null && wikiData.isNotEmpty) {
        _featureById[wikiData] = entry;
      }

      final wikipedia = props['wikipedia']?.toString();
      if (wikipedia != null && wikipedia.isNotEmpty) {
        _featureById[wikipedia] = entry;
      }
    }
  }

  /// Total number of island features in the GeoJSON dataset.
  int get totalIslandCount {
    _ensureIndexed();
    final features = _featureCollection?['features'];
    return features is List ? features.length : 0;
  }

  /// Number of islands that have a recorded population > 0 (inhabited).
  int get totalInhabitedCount {
    _ensureIndexed();
    final features = _featureCollection?['features'];
    if (features is! List) return 0;
    return features.where((f) {
      if (f is! Map<String, dynamic>) return false;
      final props = f['properties'] as Map<String, dynamic>? ?? {};
      final rawPop = props['population'];
      if (rawPop == null) return false;
      return (int.tryParse(rawPop.toString()) ?? 0) > 0;
    }).length;
  }

  String? _resolveFeatureId(
    Map<String, dynamic> feature,
    Map<String, dynamic>? props,
  ) {
    final id = (props?['id'] ?? props?['@id'] ?? feature['id'])?.toString();
    if (id == null || id.isEmpty) return null;
    return id;
  }
}


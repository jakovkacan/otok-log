// geo_json_island_painter.dart
// Renders GeoJSON Polygon / MultiPolygon outlines using Flutter's CustomPainter.
// Supports equirectangular aspect-ratio correction and polygon holes.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';

// ─────────────────────────────────────────────────────────────────────────────
// PAINTER
// ─────────────────────────────────────────────────────────────────────────────

/// Paints every Polygon / MultiPolygon ring found in a GeoJSON
/// FeatureCollection onto the Flutter canvas.
///
/// Coordinate order follows the GeoJSON spec: [longitude, latitude].
class GeoJsonIslandPainter extends CustomPainter {
  const GeoJsonIslandPainter({
    required this.geoJson,
    this.fillColor = const Color(0x4466AADD),
    this.strokeColor = const Color(0xFF1A6EA8),
    this.strokeWidth = 1.5,
    this.padding = const EdgeInsets.all(24),
    this.correctAspectRatio = true,
  });

  /// Decoded GeoJSON FeatureCollection (use `jsonDecode` from `dart:convert`).
  final Map<String, dynamic> geoJson;

  /// Island fill colour (supports alpha for a translucent water-map look).
  final Color fillColor;

  /// Outline stroke colour.
  final Color strokeColor;

  final double strokeWidth;

  /// Inset so the shape never bleeds to the widget edges.
  final EdgeInsets padding;

  /// When `true` (default) an equirectangular cosine correction is applied so
  /// the rendered shape is geographically proportional.  At ~43 °N (Vis island)
  /// one degree of longitude is ≈ 0.73 × one degree of latitude, so without
  /// this the island would appear ~37 % wider than it really is.
  final bool correctAspectRatio;

  // ── paint ──────────────────────────────────────────────────────────────────

  @override
  void paint(Canvas canvas, Size size) {
    final rings = _extractRings();
    if (rings.isEmpty) return;

    // 1 ── bounding box in geographic coordinates ────────────────────────────
    double minLon = double.infinity, maxLon = double.negativeInfinity;
    double minLat = double.infinity, maxLat = double.negativeInfinity;

    for (final ring in rings) {
      for (final coord in ring) {
        final lon = (coord[0] as num).toDouble();
        final lat = (coord[1] as num).toDouble();
        if (lon < minLon) minLon = lon;
        if (lon > maxLon) maxLon = lon;
        if (lat < minLat) minLat = lat;
        if (lat > maxLat) maxLat = lat;
      }
    }

    // 2 ── equirectangular aspect-ratio correction ───────────────────────────
    // At latitude φ, 1° of longitude spans cos(φ) × the distance of 1° of
    // latitude.  Multiplying the lon-axis by cos(φ_center) yields a flat
    // projection that preserves true shape at the centre latitude.
    final double cos = correctAspectRatio
        ? math.cos(((minLat + maxLon) / 2) * math.pi / 180)
        : 1.0;

    // Use center latitude, not (minLat + maxLon)
    final double centerLat = (minLat + maxLat) / 2;
    final double cosLatCenter = correctAspectRatio
        ? math.cos(centerLat * math.pi / 180)
        : 1.0;

    final double lonSpan = (maxLon - minLon) * cosLatCenter;
    final double latSpan = maxLat - minLat;

    if (lonSpan == 0 || latSpan == 0) return;

    // 3 ── uniform scale to fit the available draw area ──────────────────────
    final double drawW = size.width - padding.left - padding.right;
    final double drawH = size.height - padding.top - padding.bottom;

    final double scale = math.min(drawW / lonSpan, drawH / latSpan);

    // Centre the projected shape inside the padded area
    final double offsetX = padding.left + (drawW - lonSpan * scale) / 2;
    final double offsetY = padding.top + (drawH - latSpan * scale) / 2;

    // 4 ── projection function: geo → canvas ─────────────────────────────────
    Offset project(List<dynamic> coord) {
      final double lon = (coord[0] as num).toDouble();
      final double lat = (coord[1] as num).toDouble();
      // x: shift to origin, apply cosine correction, scale
      final double x = offsetX + (lon - minLon) * cosLatCenter * scale;
      // y: flip axis (latitude ↑  →  canvas y ↓)
      final double y = offsetY + (maxLat - lat) * scale;
      return Offset(x, y);
    }

    // 5 ── build a single Path with all rings ─────────────────────────────────
    // Using evenOdd fill so inner rings (holes) are correctly punched out
    // regardless of their winding direction in the source GeoJSON.
    final Path path = Path()..fillType = PathFillType.evenOdd;

    for (final ring in rings) {
      if (ring.length < 3) continue;
      final Offset start = project(ring[0]);
      path.moveTo(start.dx, start.dy);
      for (int i = 1; i < ring.length; i++) {
        final Offset pt = project(ring[i]);
        path.lineTo(pt.dx, pt.dy);
      }
      path.close();
    }

    // 6 ── draw fill then stroke ───────────────────────────────────────────────
    canvas.drawPath(
      path,
      Paint()
        ..color = fillColor
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  // ── geometry extraction ────────────────────────────────────────────────────

  /// Walks the FeatureCollection and returns every coordinate ring as a flat
  /// list: outer rings **and** hole rings (evenOdd fill handles holes).
  List<List<List<dynamic>>> _extractRings() {
    final result = <List<List<dynamic>>>[];
    final features = geoJson['features'];
    if (features is! List) return result;

    for (final feature in features) {
      if (feature is! Map) continue;
      final geometry = feature['geometry'];
      if (geometry is! Map) continue;

      final type = geometry['type'] as String?;
      final coords = geometry['coordinates'];
      if (type == null || coords == null) continue;

      switch (type) {
        case 'Polygon':
          _collectRings(coords, result);
          break;
        case 'MultiPolygon':
          if (coords is List) {
            for (final polygon in coords) {
              _collectRings(polygon, result);
            }
          }
          break;
      }
    }
    return result;
  }

  /// `polygonCoords` is a list of rings: index 0 = outer, 1..n = holes.
  void _collectRings(dynamic polygonCoords, List<List<List<dynamic>>> out) {
    if (polygonCoords is! List) return;
    for (final ring in polygonCoords) {
      if (ring is! List) continue;
      final typed = ring.whereType<List>().toList();
      if (typed.length >= 3) out.add(typed);
    }
  }

  @override
  bool shouldRepaint(GeoJsonIslandPainter old) =>
      old.geoJson != geoJson ||
      old.fillColor != fillColor ||
      old.strokeColor != strokeColor ||
      old.strokeWidth != strokeWidth ||
      old.padding != padding ||
      old.correctAspectRatio != correctAspectRatio;
}

// ─────────────────────────────────────────────────────────────────────────────
// WIDGET WRAPPER
// ─────────────────────────────────────────────────────────────────────────────

/// Convenience widget that wraps [GeoJsonIslandPainter] and falls back to
/// the current [ThemeData] primary colour when no explicit colours are given.
class IslandOutlineWidget extends StatelessWidget {
  const IslandOutlineWidget({
    super.key,
    required this.geoJson,
    this.fillColor,
    this.strokeColor,
    this.strokeWidth = 1.5,
    this.padding = const EdgeInsets.all(24),
    this.correctAspectRatio = true,
  });

  final Map<String, dynamic> geoJson;
  final Color? fillColor;
  final Color? strokeColor;
  final double strokeWidth;
  final EdgeInsets padding;
  final bool correctAspectRatio;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return CustomPaint(
      painter: GeoJsonIslandPainter(
        geoJson: geoJson,
        fillColor: fillColor ?? primary.withAlpha(64),
        // ~25 % opacity
        strokeColor: strokeColor ?? primary,
        strokeWidth: strokeWidth,
        padding: padding,
        correctAspectRatio: correctAspectRatio,
      ),
      // SizedBox.expand lets the widget fill whatever space its parent gives it.
      child: const SizedBox.expand(),
    );
  }
}

/// Looks up an island feature from the cached GeoJSON and renders it.
class CachedIslandOutlineWidget extends StatelessWidget {
  const CachedIslandOutlineWidget({
    super.key,
    required this.islandId,
    required this.index,
    this.lookupKeys = const [],
    this.fillColor,
    this.strokeColor,
    this.strokeWidth = 1.5,
    this.padding = const EdgeInsets.all(24),
    this.correctAspectRatio = true,
    this.fallback,
  });

  final String islandId;
  final GeoJsonIslandIndex index;
  final List<String> lookupKeys;
  final Color? fillColor;
  final Color? strokeColor;
  final double strokeWidth;
  final EdgeInsets padding;
  final bool correctAspectRatio;
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final geoJson = index.featureCollectionForIslandId(islandId) ??
        index.featureCollectionForKeys(lookupKeys);
    if (geoJson == null) return fallback ?? const SizedBox.shrink();

    return IslandOutlineWidget(
      geoJson: geoJson,
      fillColor: fillColor,
      strokeColor: strokeColor,
      strokeWidth: strokeWidth,
      padding: padding,
      correctAspectRatio: correctAspectRatio,
    );
  }
}

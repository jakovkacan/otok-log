import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'; // For Color, IconData
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:otoklog/core/utils/map_coordinate_utils.dart';
import 'package:otoklog/features/map/domain/entities/place_annotation.dart';

// ---------------------------------------------------------------------------
// Typedefs
// ---------------------------------------------------------------------------

/// Callback triggered when an island polygon is tapped.
typedef IslandTapCallback =
    void Function(String islandId, Map<String, dynamic> properties);

/// Callback triggered when the map is panned, zoomed, or rotated.
typedef MapInteractionCallback = void Function();

// ---------------------------------------------------------------------------
// PlaceAnnotationEntry — lightweight record used when batch-drawing markers.
// ---------------------------------------------------------------------------

/// A value object describing a single place annotation to draw on the map.
class PlaceAnnotationEntry {
  const PlaceAnnotationEntry({
    required this.id,
    required this.point,
    required this.iconData,
    this.pinColor = Colors.blue,
    this.iconColor = Colors.white,
    this.scale = 1.0,
    this.isMapPin = true,
  });

  final String id;
  final Point point;
  final IconData iconData;
  final Color pinColor;
  final Color iconColor;
  final double scale;
  final bool isMapPin;
}

// ---------------------------------------------------------------------------
// IslandMapControllerManager
// ---------------------------------------------------------------------------

/// Manages map state for the Croatia islands explorer:
///   - Loads and draws the island [FeatureCollection] GeoJSON as
///     expression-styled fill + outline + tap-target layers.
///   - Handles island polygon taps via [queryRenderedFeatures].
///   - Animates the camera to fit island bounding boxes.
///   - Draws and manages place/marker [PointAnnotation]s.
///   - Provides surgical visited-state updates without full source reloads.
class MapControllerManager {
  /* #region Properties */

  /// The underlying Mapbox map controller.
  final MapboxMap controller;

  // --- Source & Layer IDs ---

  static const String _sourceId = 'croatia-islands';
  static const String _fillLayerId = 'islands-fill';
  static const String _outlineLayerId = 'islands-outline';
  static const String _tapTargetLayerId = 'islands-tap-target';

  // --- Fill color expression ---
  static const List<Object> _baseFillColorExpression = [
    'case',
    ['==', ['get', 'visited'], true],
    '#003566', // visited: deep blue
    ['==', ['get', 'wishlisted'], true],
    '#f59e0b', // wishlisted: amber
    '#000000', // neither: irrelevant (opacity = 0)
  ];

  // --- Fill opacity expression (zoom-interpolated; hidden unless visited/wishlisted) ---
  static const List<Object> _baseFillOpacityExpression = [
    'interpolate',
    ['linear'],
    ['zoom'],
    4,
    ['case', ['any', ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]], 0.15, 0.0],
    9,
    ['case', ['any', ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]], 0.35, 0.0],
    13,
    ['case', ['any', ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]], 0.50, 0.0],
  ];

  // --- Island Layer State ---

  /// Whether the island source and layers have been added to the style.
  bool _islandLayersReady = false;

  // --- Point Annotation Manager (lazy, same pattern as original) ---

  /// Manages all place [PointAnnotation]s. Lazily initialized.
  PointAnnotationManager? _pointAnnotationManager;

  /// Guards against concurrent [PointAnnotationManager] creation races.
  Future<PointAnnotationManager?>? _pointManagerCreationFuture; // Lock/Future

  // --- Annotation State ---

  /// All active place annotations, keyed by their domain [placeId].
  final Map<String, PointAnnotation> _placeAnnotations = {};

  /// Cached camera bounds keyed by island feature id.
  final Map<String, CoordinateBounds> _islandBoundsById = {};

  /// Parsed GeoJSON feature collection, kept in sync so property patches
  /// (visited / wishlisted) can be applied and pushed back to the source.
  Map<String, dynamic>? _cachedGeoJson;

  /// Direct references into [_cachedGeoJson]'s properties maps, keyed by
  /// feature id. Mutations here are reflected in [_cachedGeoJson] immediately.
  final Map<String, Map<String, dynamic>> _featurePropsById = {};

  // --- Callbacks ---

  /// Fired when the user taps an island polygon.
  IslandTapCallback? onIslandTappedCallback;

  /// Fired on any map move (pan, zoom, rotate).
  MapInteractionCallback? onMapInteractedCallback;

  /* #endregion */

  // ---------------------------------------------------------------------------
  // Constructor
  // ---------------------------------------------------------------------------

  /// Creates an [MapControllerManager].
  ///
  /// Pass the [controller] received from the [MapboxMap] widget's
  /// [onMapCreated] callback. Provide [onIslandTappedCallback] to react to
  /// island taps and [onMapInteractedCallback] for any camera movement.
  MapControllerManager({
    required this.controller,
    this.onIslandTappedCallback,
    this.onMapInteractedCallback,
  }) {
    _assignMapInteractionListeners();
  }

  // ---------------------------------------------------------------------------
  // Listener Wiring
  // ---------------------------------------------------------------------------

  void _assignMapInteractionListeners() {
    controller.setOnMapMoveListener(_handleMapMove);
    controller.setOnMapTapListener(_handleMapTap);
  }

  void _handleMapMove(MapContentGestureContext context) {
    onMapInteractedCallback?.call();
  }

  Future<void> _handleMapTap(MapContentGestureContext context) async {
    if (!_islandLayersReady) return;

    // Query only the transparent tap-target layer so markers above it do not
    // interfere, and tiny islands at low zoom are still hittable.
    final features = await controller.queryRenderedFeatures(
      RenderedQueryGeometry.fromScreenCoordinate(context.touchPosition),
      RenderedQueryOptions(layerIds: [_tapTargetLayerId]),
    );

    if (features.isEmpty) return;

    final feature = features.first?.queriedFeature.feature;
    if (feature == null) return;

    final featureMap = Map<String, dynamic>.from(feature);
    final props = Map<String, dynamic>.from(
      featureMap['properties'] as Map? ?? {},
    );
    final id = _resolveFeatureId(featureMap, props);
    if (id == null || id.isEmpty) return;

    debugPrint('[Map] Tapped island id: $id');

    onIslandTappedCallback?.call(id, props);
  }

  // ---------------------------------------------------------------------------
  // Island GeoJSON Layers
  // ---------------------------------------------------------------------------

  /// Loads [geoJsonString] (a merged [FeatureCollection] with a `visited` bool
  /// property on each feature) into a single Mapbox source and creates three
  /// expression-driven layers:
  ///
  ///   1. `islands-fill`       — colored fill only for visited islands.
  ///   2. `islands-outline`    — outline for all islands, styled by status.
  ///   3. `islands-tap-target` — invisible fill for hit detection only.
  ///
  /// Safe to call multiple times; existing layers are removed first.
  Future<void> loadAndDrawIslands(String geoJsonString) async {
    await _removeIslandLayersIfPresent();
    _cacheIslandCoordinates(geoJsonString);

    await controller.style.addSource(
      GeoJsonSource(
        id: _sourceId,
        data: geoJsonString,
        // Feature IDs come from Firestore doc IDs embedded in the GeoJSON —
        // disable auto-generation to preserve them for updateGeoJSONSourceFeatures.
        generateId: false,
        // Douglas-Peucker simplification during tile slicing reduces vertex count
        // automatically at low zoom levels.
        tolerance: 0.5,
        // Tile buffer (px) prevents polygon seam artefacts at tile boundaries.
        buffer: 64,
      ),
    );

    // --- Layer 1: Conditional fill (visited = blue, wishlisted = amber) ---
    await controller.style.addLayer(
      FillLayer(
        id: _fillLayerId,
        sourceId: _sourceId,
        fillColorExpression: _baseFillColorExpression,
        fillOpacityExpression: _baseFillOpacityExpression,
      ),
    );

    // --- Layer 2: Outline for ALL islands ---
    // await controller.style.addLayer(
    //   LineLayer(
    //     id: _outlineLayerId,
    //     sourceId: _sourceId,
    //     lineColorExpression: [
    //       'case',
    //       [
    //         '==',
    //         ['get', 'visited'],
    //         true,
    //       ],
    //       '#1d4ed8', // visited: deep blue
    //       '#94a3b8', // unvisited: muted slate
    //     ],
    //     lineWidthExpression: [
    //       'interpolate',
    //       ['linear'],
    //       ['zoom'],
    //       4,
    //       [
    //         'case',
    //         [
    //           '==',
    //           ['get', 'visited'],
    //           true,
    //         ],
    //         0.8,
    //         0.4,
    //       ],
    //       9,
    //       [
    //         'case',
    //         [
    //           '==',
    //           ['get', 'visited'],
    //           true,
    //         ],
    //         1.5,
    //         0.8,
    //       ],
    //       14,
    //       [
    //         'case',
    //         [
    //           '==',
    //           ['get', 'visited'],
    //           true,
    //         ],
    //         2.5,
    //         1.2,
    //       ],
    //     ],
    //     // Islands fade in gracefully as the user zooms towards Croatia.
    //     lineOpacityExpression: [
    //       'interpolate',
    //       ['linear'],
    //       ['zoom'],
    //       3,
    //       0.3,
    //       7,
    //       1.0,
    //     ],
    //   ),
    // );

    // --- Layer 3: Transparent fill — tap hit detection ONLY ---
    // A dedicated layer isolates polygon taps from marker taps: markers are
    // placed above this layer so tapping a marker does NOT fire the island
    // callback (markers are not in this layer's query results).
    await controller.style.addLayer(
      FillLayer(
        id: _tapTargetLayerId,
        sourceId: _sourceId,
        fillColorExpression: ['literal', '#000000'],
        fillOpacityExpression: ['literal', 0.0],
      ),
    );

    _islandLayersReady = true;
  }

  /// Updates the `visited` flag for a single island by patching the in-memory
  /// GeoJSON and pushing the updated source data to Mapbox.
  Future<void> markIslandVisited(String islandId, {bool visited = true}) async {
    await _patchFeatureProperty(islandId, 'visited', visited);
  }

  Future<void> highlightIsland(String islandId) async {
    final isHighlighted = [
      'any',
      ['==', ['get', 'id'], islandId],
      ['==', ['get', '@id'], islandId],
    ];

    await Future.wait([
      controller.style.setStyleLayerProperty(
        _fillLayerId,
        'fill-color',
        jsonEncode([
          'case',
          isHighlighted,
          '#f97316', // highlighted: orange
          ['==', ['get', 'visited'], true],
          '#003566', // visited: blue
          ['==', ['get', 'wishlisted'], true],
          '#f59e0b', // wishlisted: amber
          '#000000',
        ]),
      ),
      // Also update opacity so unvisited/unwishlisted islands are visible when highlighted.
      controller.style.setStyleLayerProperty(
        _fillLayerId,
        'fill-opacity',
        jsonEncode([
          'interpolate',
          ['linear'],
          ['zoom'],
          4,
          [
            'case',
            ['any', isHighlighted, ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]],
            0.15,
            0.0,
          ],
          9,
          [
            'case',
            ['any', isHighlighted, ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]],
            0.35,
            0.0,
          ],
          13,
          [
            'case',
            ['any', isHighlighted, ['==', ['get', 'visited'], true], ['==', ['get', 'wishlisted'], true]],
            0.50,
            0.0,
          ],
        ]),
      ),
    ]);
  }

  Future<void> clearHighlight() async {
    await Future.wait([
      controller.style.setStyleLayerProperty(
        _fillLayerId,
        'fill-color',
        jsonEncode(_baseFillColorExpression),
      ),
      controller.style.setStyleLayerProperty(
        _fillLayerId,
        'fill-opacity',
        jsonEncode(_baseFillOpacityExpression),
      ),
    ]);
  }

  /// Updates the `wishlisted` flag for a single island by patching the in-memory
  /// GeoJSON and pushing the updated source data to Mapbox.
  Future<void> patchIslandWishlisted({
    required String islandId,
    required bool wishlisted,
  }) async {
    await _patchFeatureProperty(islandId, 'wishlisted', wishlisted);
  }

  Future<void> replaceVisitedFromAsset(
    String geoJsonAsset,
    Set<String> visitedIds,
  ) async {
    final raw = await rootBundle.loadString(geoJsonAsset);
    final fc = jsonDecode(raw) as Map<String, dynamic>;

    for (final feature in fc['features'] as List) {
      final id = (feature['properties'] as Map)['id'] as String?;
      (feature['properties'] as Map)['visited'] = visitedIds.contains(id);
    }

    await controller.style.setStyleSourceProperty(
      _sourceId,
      'data',
      jsonEncode(fc),
    );

    await controller.style.setStyleLayerProperty(
      'islands-fill',
      'fill-color',
      jsonEncode([
        'case',
        [
          '==',
          ['get', 'visited'],
          true,
        ],
        '#22c55e',
        '#3b82f6',
      ]),
    );
  }

  Future<void> patchIslandVisited({
    required String islandId,
    required bool visited,
  }) async {
    await markIslandVisited(islandId, visited: visited);
  }

  Future<void> patchIslandsVisited({
    required String islandId,
    required bool visited,
  }) async {
    await markIslandVisited(islandId, visited: visited);
  }

  Future<double> currentZoom() async {
    return (await controller.getCameraState()).zoom;
  }

  Future<void> setMapStyle(String styleUri) async {
    await controller.loadStyleURI(styleUri);
  }

  Future<void> swapGeoJsonLod(double zoom) async {
    // Intentionally disabled.
    // GeoJSON is fetched from server config; do not replace source data from
    // app assets. Mapbox handles visual detail by zoom level internally.
  }

  // Called on camera idle:
  Future<void> onCameraIdle() async {
    // Intentionally a no-op; keep for backward compatibility.
  }

  /// Removes all island-related layers and the source from the map style.
  /// Silently absorbs errors if layers do not exist (e.g. after style reload).
  Future<void> _removeIslandLayersIfPresent() async {
    if (!_islandLayersReady) return;

    // Layers must be removed before their source to satisfy the style spec.
    for (final layerId in [_tapTargetLayerId, _outlineLayerId, _fillLayerId]) {
      try {
        await controller.style.removeStyleLayer(layerId);
      } catch (_) {}
    }
    try {
      await controller.style.removeStyleSource(_sourceId);
    } catch (_) {}

    _islandLayersReady = false;
    _cachedGeoJson = null;
    _featurePropsById.clear();
  }

  // ---------------------------------------------------------------------------
  // Camera
  // ---------------------------------------------------------------------------

  /// Animates the camera to fit the bounding box of an island polygon.
  ///
  /// The island ring coordinates are resolved from the cached GeoJSON loaded
  /// by [loadAndDrawIslands].
  /// [padding] adds screen-space inset (px) so the island is not flush with
  /// the viewport edge; defaults to extra bottom padding for a detail sheet.
  Future<void> flyToIslandBounds(
    String islandId, {
    MbxEdgeInsets? padding,
    Duration duration = const Duration(milliseconds: 900),
  }) async {
    final bounds = _islandBoundsById[islandId];
    if (bounds == null) return;

    // Let the SDK compute the optimal zoom and center for these bounds.
    final cameraOptions = await controller.cameraForCoordinateBounds(
      bounds,
      padding ?? MbxEdgeInsets(top: 72, left: 48, bottom: 72, right: 48),
      null, // bearing — preserve current
      null, // pitch  — preserve current
      null,
      null,
    );

    await controller.flyTo(
      cameraOptions,
      MapAnimationOptions(duration: duration.inMilliseconds),
    );
  }

  /// Flies the camera to [point] at [zoom]. Useful for focusing on a marker
  /// or a search result without needing a bounding box.
  Future<void> flyToPoint(
    Point point, {
    double zoom = 12.0,
    double? bearing,
    double? pitch,
    MbxEdgeInsets? padding,
    Duration duration = const Duration(milliseconds: 800),
  }) async {
    await controller.flyTo(
      CameraOptions(
        center: point,
        zoom: zoom,
        bearing: bearing,
        pitch: pitch,
        padding: padding,
      ),
      MapAnimationOptions(duration: duration.inMilliseconds),
    );
  }

  /// Eases the camera to a full [CameraState] snapshot (center, zoom, bearing,
  /// pitch). Pass [animate: false] for immediate jumps.
  Future<void> updateCameraState(
    CameraState state, {
    Duration duration = const Duration(seconds: 1),
    bool animate = true,
  }) async {
    await controller.easeTo(
      CameraOptions(
        center: state.center,
        zoom: state.zoom,
        bearing: state.bearing,
        pitch: state.pitch,
        padding: MbxEdgeInsets(right: 0, left: 0, top: 0, bottom: 0),
      ),
      MapAnimationOptions(duration: animate ? duration.inMilliseconds : 0),
    );
  }

  /// Snapshots the current [CameraState] without triggering any animation.
  Future<CameraState> getCurrentCameraState() async {
    return controller.getCameraState();
  }

  /// Cancels any in-progress programmatic camera animation immediately.
  Future<void> stopCameraAnimation() async {
    await controller.cancelCameraAnimation();
  }

  // ---------------------------------------------------------------------------
  // Place / Marker Annotations
  // ---------------------------------------------------------------------------

  /// Lazily initializes and returns the [PointAnnotationManager].
  ///
  /// If creation is already in progress the existing future is awaited to
  /// prevent duplicate managers. On error the lock is cleared so the next
  /// call retries cleanly.
  Future<PointAnnotationManager?>
  _getOrInitializePointAnnotationManager() async {
    if (_pointAnnotationManager != null) {
      return _pointAnnotationManager;
    }

    // If creation is already in progress, return the existing future.
    if (_pointManagerCreationFuture != null) {
      return await _pointManagerCreationFuture;
    }

    // Start creation process and store the future as the lock.
    _pointManagerCreationFuture = controller.annotations
        .createPointAnnotationManager()
        .then((manager) {
          _pointAnnotationManager = manager; // Assign once complete
          return manager;
        })
        .catchError((error) {
          _pointManagerCreationFuture = null; // Clear lock so it can be retried
          throw Exception('Failed to create PointAnnotationManager: $error');
        });

    return await _pointManagerCreationFuture;
  }

  /// Adds a single place annotation at [entry.point].
  ///
  /// [optionsBuilder] converts the entry into a [PointAnnotationOptions];
  /// pass your existing [MapService.preparePointAnnotation] adapter here.
  Future<void> addPlaceAnnotation(
    PlaceAnnotationEntry entry, {
    required Future<PointAnnotationOptions> Function(PlaceAnnotationEntry)
    optionsBuilder,
  }) async {
    final manager = await _getOrInitializePointAnnotationManager();
    if (manager == null) return;

    final options = await optionsBuilder(entry);
    final annotation = await manager.create(options);
    _placeAnnotations[entry.id] = annotation;
  }

  /// Clears existing annotations and batch-draws [entries] via [createMulti]
  /// — a single Mapbox SDK call regardless of how many entries are provided.
  ///
  /// Options are built concurrently on a background isolate via [compute] to
  /// prevent jank when [entries] contains tens of markers.
  Future<void> drawAllPlaceAnnotations(List<PlaceAnnotation> entries) async {
    await clearPlaceAnnotations();
    if (entries.isEmpty) return;

    final manager = await _getOrInitializePointAnnotationManager();
    if (manager == null) return;

    final optionsList = entries.map(_buildPointAnnotationOptions).toList();

    final created = await manager.createMulti(optionsList);

    for (int i = 0; i < created.length; i++) {
      if (created[i] != null) {
        _placeAnnotations[entries[i].id] = created[i]!;
      }
    }
  }

  /// Enlarges the marker for [placeId] to 1.5× its normal icon size and
  /// forces a re-render by nudging the opacity value.
  Future<void> enlargePlaceAnnotation(String placeId) async {
    final manager = await _getOrInitializePointAnnotationManager();
    if (manager == null) return;

    final annotation = _placeAnnotations[placeId];
    if (annotation == null) return;

    annotation.iconSize = 1.5;
    // Force re-render: opacity 1.0 is sometimes considered unchanged by the
    // SDK, so nudge it if the annotation is already at full opacity.
    annotation.iconOpacity = (annotation.iconOpacity != 1) ? 0.99 : 1.0;
    await manager.update(annotation);
  }

  /// Resets the marker for [placeId] to its default size.
  Future<void> resetPlaceAnnotationSize(String placeId) async {
    final manager = await _getOrInitializePointAnnotationManager();
    if (manager == null) return;

    final annotation = _placeAnnotations[placeId];
    if (annotation == null) return;

    annotation.iconSize = 1.0;
    annotation.iconOpacity = 1.0;
    await manager.update(annotation);
  }

  /// Removes the annotation for [placeId] from the map and internal cache.
  Future<void> removePlaceAnnotation(String placeId) async {
    final annotation = _placeAnnotations[placeId];
    if (annotation == null) return;

    final manager = await _getOrInitializePointAnnotationManager();
    await manager?.delete(annotation);
    _placeAnnotations.remove(placeId);
  }

  /// Deletes all place annotations and clears internal tracking state.
  Future<void> clearPlaceAnnotations() async {
    final manager = await _getOrInitializePointAnnotationManager();
    if (manager == null) return;

    await manager.deleteAll();
    _placeAnnotations.clear();
  }

  void _cacheIslandCoordinates(String geoJsonString) {
    _islandBoundsById.clear();
    _featurePropsById.clear();

    final decoded = jsonDecode(geoJsonString) as Map<String, dynamic>;
    _cachedGeoJson = decoded;

    final features =
        (decoded['features'] as List?)?.cast<dynamic>() ?? const [];

    for (final rawFeature in features) {
      final feature = rawFeature as Map<String, dynamic>;
      final id = _extractFeatureId(feature);
      if (id == null || id.isEmpty) continue;

      final geometry = feature['geometry'] as Map<String, dynamic>?;
      final bounds = coordinateBoundsFromGeoJsonGeometry(geometry);
      if (bounds != null) _islandBoundsById[id] = bounds;

      // Store a direct reference to the mutable properties map so that
      // _patchFeatureProperty can update it in O(1) without searching the list.
      final props = feature['properties'];
      if (props is Map<String, dynamic>) {
        // Normalize to `properties.id` so style expressions and DB IDs align.
        props['id'] = id;
        _featurePropsById[id] = props;

        final topLevelId = feature['id']?.toString();
        if (topLevelId != null && topLevelId.isNotEmpty) {
          _featurePropsById[topLevelId] = props;
        }

        final osmId = props['@id']?.toString();
        if (osmId != null && osmId.isNotEmpty) {
          _featurePropsById[osmId] = props;
        }
      }
    }
  }

  /// Patches a single property on one island feature, then pushes the updated
  /// GeoJSON string back to the Mapbox source so the layer expressions re-render.
  Future<void> _patchFeatureProperty(
    String islandId,
    String key,
    Object value,
  ) async {
    if (!_islandLayersReady || _cachedGeoJson == null) return;
    final props = _featurePropsById[islandId];
    if (props == null) return;

    props[key] = value;

    await controller.style.setStyleSourceProperty(
      _sourceId,
      'data',
      jsonEncode(_cachedGeoJson),
    );
  }

  String? _extractFeatureId(Map<String, dynamic> feature) {
    final props = feature['properties'] as Map<String, dynamic>?;
    return _resolveFeatureId(feature, props);
  }

  String? _resolveFeatureId(
    Map<String, dynamic> feature,
    Map<String, dynamic>? props,
  ) {
    final id = (props?['id'] ?? props?['@id'] ?? feature['id'])?.toString();
    if (id == null || id.isEmpty) return null;
    return id;
  }

  PointAnnotationOptions _buildPointAnnotationOptions(PlaceAnnotation entry) {
    return PointAnnotationOptions(
      geometry: Point(coordinates: entry.coordinates),
      iconImage: entry.iconImageName,
      iconSize: entry.iconSize,
      textField: entry.label,
    );
  }

  // ---------------------------------------------------------------------------
  // Map UI Configuration
  // ---------------------------------------------------------------------------

  /// Configures visibility of map chrome elements.
  /// Call once inside [onStyleLoadedCallback] or just after map creation.
  Future<void> configureMapUI({
    bool showAttribution = false,
    bool showLogo = false,
    bool showScaleBar = false,
    bool showCompass = false,
  }) async {
    await controller.attribution.updateSettings(
      AttributionSettings(enabled: showAttribution),
    );
    await controller.logo.updateSettings(LogoSettings(enabled: showLogo));
    await controller.scaleBar.updateSettings(
      ScaleBarSettings(enabled: showScaleBar),
    );
    await controller.compass.updateSettings(
      CompassSettings(enabled: showCompass),
    );
  }

  /// Disables all user gesture interactions. Useful for static preview cards.
  Future<void> disableGestures() async {
    await controller.gestures.updateSettings(
      GesturesSettings(
        doubleTapToZoomInEnabled: false,
        doubleTouchToZoomOutEnabled: false,
        rotateEnabled: false,
        pitchEnabled: false,
        scrollEnabled: false,
        pinchPanEnabled: false,
        pinchToZoomEnabled: false,
        quickZoomEnabled: false,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Removes all managed layers, sources, and annotations.
  ///
  /// Call inside the enclosing widget's [dispose] or the BLoC's [close] to
  /// prevent dangling Mapbox SDK references during hot-reload cycles.
  Future<void> dispose() async {
    await _removeIslandLayersIfPresent();
    await clearPlaceAnnotations();
  }
}

// ---------------------------------------------------------------------------
// GeoJSON merge helper (top-level, safe to use with compute())
// ---------------------------------------------------------------------------

/// Input type for [mergeVisitedIntoGeoJson].
class MergeVisitedInput {
  const MergeVisitedInput({required this.rawGeoJson, required this.visitedIds});

  final String rawGeoJson;
  final Set<String> visitedIds;
}

/// Merges a set of visited island IDs into a raw [FeatureCollection] JSON
/// string, embedding `"visited": true/false` on each feature's properties.
///
/// Run inside [compute] to keep JSON parsing off the UI thread:
/// ```dart
/// final merged = await compute(
///   mergeVisitedIntoGeoJson,
///   MergeVisitedInput(rawGeoJson: cached, visitedIds: userVisited),
/// );
/// await mapManager.loadAndDrawIslands(merged);
/// ```
String mergeVisitedIntoGeoJson(MergeVisitedInput input) {
  final fc = jsonDecode(input.rawGeoJson) as Map<String, dynamic>;
  final features = fc['features'] as List<dynamic>;

  for (final f in features) {
    final feature = f as Map<String, dynamic>;
    final id = feature['id'] as String?;
    (feature['properties'] as Map<String, dynamic>)['visited'] = input
        .visitedIds
        .contains(id);
  }

  return jsonEncode(fc);
}

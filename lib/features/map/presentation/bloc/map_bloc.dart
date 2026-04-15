import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:otoklog/core/services/map_controller_manager.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/domain/entities/place_annotation.dart';

part 'map_event.dart';
part 'map_state.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  // ── Static defaults ─────────────────────────────────────────────────────────

  static final CameraState fallbackCameraState = CameraState(
    center: Point(coordinates: Position(16.45, 43.5)), // Dalmatian coast
    zoom: 7.5,
    pitch: 0.0,
    bearing: 0.0,
    padding: MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0),
  );

  // Debug-only toggle: quickly visualize visited styling on first map load.
  static const _debugRandomHalfVisitedOnLoad = kDebugMode;

  // ── Fields ──────────────────────────────────────────────────────────────────

  MapControllerManager? _mapManager;
  MapControllerManager? get mapManager => _mapManager;

  // Two-latch bootstrap: both must be non-null before _tryBootstrapMap proceeds.
  bool _isMapControllerReady = false;
  String? _pendingGeoJson; // merged (visited flags injected)
  Set<String>? _pendingVisitedIds;

  // ── Constructor ─────────────────────────────────────────────────────────────

  MapBloc() : super(const MapInitial()) {
    on<MapLoadInitialized>(_onMapLoadInitialized);
    on<MapCreated>(_onMapCreated);
    on<IslandsGeoJsonLoaded>(_onIslandsGeoJsonLoaded);
    on<VisitedIdsRefreshed>(_onVisitedIdsRefreshed);
    on<IslandFeatureTapped>(_onIslandFeatureTapped);
    on<IslandPreviewDismissed>(_onIslandPreviewDismissed);
    on<IslandVisitedToggled>(_onIslandVisitedToggled);
    on<FlyToIsland>(_onFlyToIsland);
    on<PlaceAnnotationsUpdated>(_onPlaceAnnotationsUpdated);
    on<PlaceAnnotationsCleared>(_onPlaceAnnotationsCleared);
    on<MapCameraIdle>(_onMapCameraIdle);
    on<MapUnfocused>(_onMapUnfocused);
    on<UpdateMapStyle>(_onUpdateMapStyle);
  }

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  @override
  Future<void> close() async {
    await _mapManager?.dispose();
    return super.close();
  }

  // ── Handlers ─────────────────────────────────────────────────────────────────

  // region — Bootstrap

  Future<void> _onMapLoadInitialized(
    MapLoadInitialized event,
    Emitter<MapState> emit,
  ) async {
    if (state is! MapInitial) return;
    emit(const MapLoadInProgress());
    // MapCreated and IslandsGeoJsonLoaded are expected to arrive independently.
    // _tryBootstrapMap will fire MapLoadSuccess once both latches are set.
  }

  void _onMapCreated(MapCreated event, Emitter<MapState> emit) {
    _mapManager = MapControllerManager(
      controller: event.controller,
      onIslandTappedCallback: (featureId, properties) {
        add(IslandFeatureTapped(featureId: featureId, properties: properties));
      },
      onMapInteractedCallback: () {
        // Any pan/zoom while a preview is open → dismiss it.
        if (state is IslandPreviewActive) {
          add(const IslandPreviewDismissed());
        }
      },
    );

    _isMapControllerReady = true;
    _tryBootstrapMap(emit);
  }

  Future<void> _onIslandsGeoJsonLoaded(
    IslandsGeoJsonLoaded event,
    Emitter<MapState> emit,
  ) async {
    final effectiveVisitedIds = _debugRandomHalfVisitedOnLoad
        ? _pickRandomHalfVisitedIds(event.geoJson)
        : event.visitedIds;

    // Merge `visited: true/false` into each feature's properties off the main
    // thread. The controller manager reads this flag for fill-color expressions.
    final merged = await compute(
      _mergeVisitedFlags,
      _MergeInput(geoJson: event.geoJson, visitedIds: effectiveVisitedIds),
    );

    _pendingGeoJson = merged;
    _pendingVisitedIds = effectiveVisitedIds;
    _tryBootstrapMap(emit);
  }

  // endregion

  // region — Visited state

  Future<void> _onVisitedIdsRefreshed(
    VisitedIdsRefreshed event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    final previous = currentState.visitedIslandIds;
    final next = event.visitedIds;

    // Compute the symmetric difference — only patch changed features.
    final gained = next.difference(previous);
    final lost = previous.difference(next);

    for (final id in gained) {
      await _mapManager?.patchIslandVisited(islandId: id, visited: true);
    }
    for (final id in lost) {
      await _mapManager?.patchIslandVisited(islandId: id, visited: false);
    }

    // Update _pendingVisitedIds so that a style reload uses fresh data.
    _pendingVisitedIds = next;

    if (currentState is IslandPreviewActive) {
      final wasVisited = previous.contains(currentState.selectedIsland.id);
      final isNowVisited = next.contains(currentState.selectedIsland.id);
      final updatedIsland = wasVisited != isNowVisited
          ? currentState.selectedIsland.copyWith(isVisited: isNowVisited)
          : currentState.selectedIsland;

      emit(
        currentState.copyWith(
          visitedIslandIds: next,
          selectedIsland: updatedIsland,
        ),
      );
    } else {
      emit(currentState.copyWith(visitedIslandIds: next));
    }
  }

  // endregion

  // region — Island interaction

  Future<void> _onIslandFeatureTapped(
    IslandFeatureTapped event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    // If the same island is tapped again while previewed, do nothing.
    if (currentState is IslandPreviewActive &&
        currentState.selectedIsland.id == event.featureId) {
      return;
    }

    // Clear previous highlight before setting a new one.
    if (currentState is IslandPreviewActive) {
      await _mapManager?.clearHighlight();
    }

    final island = IslandSummary.fromGeoJsonProperties(
      id: event.featureId,
      properties: event.properties,
      isVisited: currentState.visitedIslandIds.contains(event.featureId),
    );

    await _mapManager?.flyToIslandBounds(
      event.featureId,
      padding: MbxEdgeInsets(top: 56, left: 56, bottom: 56, right: 56),
    );

    await _mapManager?.highlightIsland(event.featureId);

    emit(
      IslandPreviewActive(
        visitedIslandIds: currentState.visitedIslandIds,
        annotations: currentState.annotations,
        currentStyleUri: currentState.currentStyleUri,
        selectedIsland: island,
      ),
    );
  }

  void _onIslandPreviewDismissed(
    IslandPreviewDismissed event,
    Emitter<MapState> emit,
  ) {
    final currentState = state;
    if (currentState is! IslandPreviewActive) return;

    _mapManager?.clearHighlight();

    emit(
      MapLoadSuccess(
        visitedIslandIds: currentState.visitedIslandIds,
        annotations: currentState.annotations,
        currentStyleUri: currentState.currentStyleUri,
      ),
    );
  }

  Future<void> _onIslandVisitedToggled(
    IslandVisitedToggled event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    final wasVisited = currentState.visitedIslandIds.contains(event.islandId);
    final updated = Set<String>.from(currentState.visitedIslandIds);
    wasVisited ? updated.remove(event.islandId) : updated.add(event.islandId);

    // Surgical patch — no re-tiling, just a feature-state write.
    await _mapManager?.patchIslandVisited(
      islandId: event.islandId,
      visited: !wasVisited,
    );

    _pendingVisitedIds = updated;

    if (currentState is IslandPreviewActive) {
      final updatedIsland = currentState.selectedIsland.id == event.islandId
          ? currentState.selectedIsland.copyWith(isVisited: !wasVisited)
          : currentState.selectedIsland;

      emit(
        currentState.copyWith(
          visitedIslandIds: updated,
          selectedIsland: updatedIsland,
        ),
      );
    } else {
      emit(currentState.copyWith(visitedIslandIds: updated));
    }
  }

  Future<void> _onFlyToIsland(FlyToIsland event, Emitter<MapState> emit) async {
    if (_mapManager == null) return;
    await _mapManager!.flyToIslandBounds(event.islandId);
  }

  // endregion

  // region — Annotations

  Future<void> _onPlaceAnnotationsUpdated(
    PlaceAnnotationsUpdated event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    await _mapManager?.drawAllPlaceAnnotations(event.annotations);

    if (currentState is IslandPreviewActive) {
      emit(currentState.copyWith(annotations: event.annotations));
    } else {
      emit(currentState.copyWith(annotations: event.annotations));
    }
  }

  Future<void> _onPlaceAnnotationsCleared(
    PlaceAnnotationsCleared event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    await _mapManager?.clearPlaceAnnotations();

    if (currentState is IslandPreviewActive) {
      emit(currentState.copyWith(annotations: const []));
    } else {
      emit(currentState.copyWith(annotations: const []));
    }
  }

  // endregion

  // region — Camera / style

  Future<void> _onMapCameraIdle(
    MapCameraIdle event,
    Emitter<MapState> emit,
  ) async {
    // Intentionally a no-op.
    // GeoJSON is server-provided; Mapbox handles geometry detail by zoom.
  }

  void _onMapUnfocused(MapUnfocused event, Emitter<MapState> emit) {
    if (state is IslandPreviewActive) {
      add(const IslandPreviewDismissed());
    }
  }

  Future<void> _onUpdateMapStyle(
    UpdateMapStyle event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    await _mapManager?.setMapStyle(event.styleUri);

    // A style swap destroys all custom sources/layers — rebuild them.
    if (_pendingGeoJson != null) {
      await _mapManager?.loadAndDrawIslands(_pendingGeoJson!);
    }
    if (currentState.annotations.isNotEmpty) {
      await _mapManager?.drawAllPlaceAnnotations(currentState.annotations);
    }

    if (currentState is IslandPreviewActive) {
      // Re-highlight the selected island after layer rebuild.
      await _mapManager?.highlightIsland(currentState.selectedIsland.id);
      emit(currentState.copyWith(currentStyleUri: event.styleUri));
    } else {
      emit(currentState.copyWith(currentStyleUri: event.styleUri));
    }
  }

  // endregion

  // ── Private helpers ──────────────────────────────────────────────────────────

  /// Called every time a latch value changes. Proceeds only when both
  /// [_isMapControllerReady] and [_pendingGeoJson] are set.
  /// Emits [MapLoadSuccess] immediately so the UI renders, then fires the
  /// async draw in the background (avoids holding the emit open for I/O).
  void _tryBootstrapMap(Emitter<MapState> emit) {
    if (!_isMapControllerReady) return;
    if (_pendingGeoJson == null || _pendingVisitedIds == null) return;
    if (state is MapLoadSuccess) return; // already bootstrapped

    emit(MapLoadSuccess(visitedIslandIds: _pendingVisitedIds!));

    // Fire-and-forget — controller draw runs after emit returns.
    _mapManager?.loadAndDrawIslands(_pendingGeoJson!);
  }

  Set<String> _pickRandomHalfVisitedIds(String geoJson) {
    final decoded = jsonDecode(geoJson) as Map<String, dynamic>;
    final features = (decoded['features'] as List?)?.cast<dynamic>() ?? const [];

    final allIds = <String>[];
    for (final raw in features) {
      final feature = raw as Map<String, dynamic>;
      final props = feature['properties'] as Map<String, dynamic>?;
      final id = (feature['id'] ?? props?['id'] ?? props?['@id'])?.toString();
      if (id != null && id.isNotEmpty) {
        allIds.add(id);
      }
    }

    allIds.shuffle(Random());
    final halfCount = allIds.length ~/ 2;
    return allIds.take(halfCount).toSet();
  }
}

// ── Isolate helpers (top-level for compute()) ────────────────────────────────

class _MergeInput {
  const _MergeInput({required this.geoJson, required this.visitedIds});

  final String geoJson;
  final Set<String> visitedIds;
}

/// Injects `"visited": true/false` into each feature's property map so that
/// Mapbox fill-color expressions can read `["get", "visited"]` directly.
/// Runs in a separate isolate via [compute].
String _mergeVisitedFlags(_MergeInput input) {
  final decoded = jsonDecode(input.geoJson) as Map<String, dynamic>;
  final features = (decoded['features'] as List).cast<Map<String, dynamic>>();

  for (final feature in features) {
    final props = Map<String, dynamic>.from(
      feature['properties'] as Map? ?? {},
    );
    // Resolve the feature's own ID using the same logic as the tap handler.
    final id = (props['id'] ?? props['@id'] ?? '').toString();
    props['visited'] = input.visitedIds.contains(id);
    feature['properties'] = props;
  }

  return jsonEncode(decoded);
}

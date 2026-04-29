import 'dart:async';
import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:otoklog/core/services/map_controller_manager.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/domain/entities/place_annotation.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';

part 'map_event.dart';
part 'map_state.dart';

class MapBloc extends Bloc<MapEvent, MapState> {
  // ── Static defaults ─────────────────────────────────────────────────────────

  static final CameraState fallbackCameraState = CameraState(
    center: Point(coordinates: Position(16.45, 43.5)),
    zoom: 7.5,
    pitch: 0.0,
    bearing: 0.0,
    padding: MbxEdgeInsets(top: 0, left: 0, bottom: 0, right: 0),
  );

  // ── Fields ──────────────────────────────────────────────────────────────────

  final AuthRepository _authRepository;
  final IslandRepository _islandRepository;

  MapControllerManager? _mapManager;
  MapControllerManager? get mapManager => _mapManager;

  StreamSubscription<dynamic>? _authStateSubscription;
  StreamSubscription<dynamic>? _userStreamSubscription;
  String? _subscribedUserId;

  // Bootstrap latches: all three must be satisfied before _tryBootstrapMap proceeds.
  bool _isMapControllerReady = false;
  bool _initialUserDataLoaded = false; // true after first UserIslandIdsRefreshed
  String? _rawGeoJson;      // original unmerged GeoJSON, kept for style-reload rebuilds
  String? _pendingGeoJson;  // merged (visited + wishlisted flags injected)
  Set<String> _pendingVisitedIds = const {};
  Set<String> _pendingWishlistedIds = const {};

  // ── Constructor ─────────────────────────────────────────────────────────────

  MapBloc({
    required AuthRepository authRepository,
    required IslandRepository islandRepository,
  })  : _authRepository = authRepository,
        _islandRepository = islandRepository,
        super(const MapInitial()) {
    on<MapLoadInitialized>(_onMapLoadInitialized);
    on<MapCreated>(_onMapCreated);
    on<IslandsGeoJsonLoaded>(_onIslandsGeoJsonLoaded);
    on<UserIslandIdsRefreshed>(_onUserIslandIdsRefreshed);
    on<IslandFeatureTapped>(_onIslandFeatureTapped);
    on<IslandPreviewDismissed>(_onIslandPreviewDismissed);
    on<IslandVisitedToggled>(_onIslandVisitedToggled);
    on<IslandWishlistToggled>(_onIslandWishlistToggled);
    on<FlyToIsland>(_onFlyToIsland);
    on<PlaceAnnotationsUpdated>(_onPlaceAnnotationsUpdated);
    on<PlaceAnnotationsCleared>(_onPlaceAnnotationsCleared);
    on<MapCameraIdle>(_onMapCameraIdle);
    on<MapUnfocused>(_onMapUnfocused);
    on<UpdateMapStyle>(_onUpdateMapStyle);

    _subscribeToAuthAndUserStreams();
  }

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  @override
  Future<void> close() async {
    await _authStateSubscription?.cancel();
    await _userStreamSubscription?.cancel();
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
  }

  Future<void> _onMapCreated(MapCreated event, Emitter<MapState> emit) async {
    _mapManager = MapControllerManager(
      controller: event.controller,
      onIslandTappedCallback: (featureId, properties) {
        add(IslandFeatureTapped(featureId: featureId, properties: properties));
      },
      onMapInteractedCallback: () {
        if (state is IslandPreviewActive) {
          add(const IslandPreviewDismissed());
        }
      },
    );

    _isMapControllerReady = true;
    await _tryBootstrapMap(emit);
  }

  Future<void> _onIslandsGeoJsonLoaded(
    IslandsGeoJsonLoaded event,
    Emitter<MapState> emit,
  ) async {
    _rawGeoJson = event.geoJson;

    // Only merge immediately if user data has already arrived. Otherwise the
    // merge would capture empty _pendingVisitedIds and race against
    // _onUserIslandIdsRefreshed's own compute, potentially bootstrapping with
    // no visited flags. When user data hasn't arrived yet,
    // _onUserIslandIdsRefreshed will trigger the merge + bootstrap itself.
    if (!_initialUserDataLoaded) return;

    _pendingGeoJson = await compute(
      _mergeIslandFlags,
      _MergeInput(
        geoJson: _rawGeoJson!,
        visitedIds: _pendingVisitedIds,
        wishlistedIds: _pendingWishlistedIds,
      ),
    );

    await _tryBootstrapMap(emit);
  }

  // endregion

  // region — Island IDs stream

  Future<void> _onUserIslandIdsRefreshed(
    UserIslandIdsRefreshed event,
    Emitter<MapState> emit,
  ) async {
    _pendingVisitedIds = event.visitedIds;
    _pendingWishlistedIds = event.wishlistedIds;

    final currentState = state;
    if (currentState is! MapLoadSuccess) {
      // Pre-bootstrap: mark user data received, re-merge with fresh IDs, then
      // attempt bootstrap. _tryBootstrapMap is a no-op if the map isn't ready.
      _initialUserDataLoaded = true;
      if (_rawGeoJson != null) {
        _pendingGeoJson = await compute(
          _mergeIslandFlags,
          _MergeInput(
            geoJson: _rawGeoJson!,
            visitedIds: _pendingVisitedIds,
            wishlistedIds: _pendingWishlistedIds,
          ),
        );
        await _tryBootstrapMap(emit);
      }
      return;
    }

    // Post-bootstrap: surgical feature-state patches for changed islands.
    final gainedVisited = event.visitedIds.difference(currentState.visitedIslandIds);
    final lostVisited = currentState.visitedIslandIds.difference(event.visitedIds);
    final gainedWishlisted =
        event.wishlistedIds.difference(currentState.wishlistedIslandIds);
    final lostWishlisted =
        currentState.wishlistedIslandIds.difference(event.wishlistedIds);

    for (final id in gainedVisited) {
      await _mapManager?.patchIslandVisited(islandId: id, visited: true);
    }
    for (final id in lostVisited) {
      await _mapManager?.patchIslandVisited(islandId: id, visited: false);
    }
    for (final id in gainedWishlisted) {
      await _mapManager?.patchIslandWishlisted(islandId: id, wishlisted: true);
    }
    for (final id in lostWishlisted) {
      await _mapManager?.patchIslandWishlisted(islandId: id, wishlisted: false);
    }

    if (currentState is IslandPreviewActive) {
      final id = currentState.selectedIsland.id;
      final updatedIsland = currentState.selectedIsland.copyWith(
        isVisited: event.visitedIds.contains(id),
        isWishlisted: event.wishlistedIds.contains(id),
      );
      emit(currentState.copyWith(
        visitedIslandIds: event.visitedIds,
        wishlistedIslandIds: event.wishlistedIds,
        selectedIsland: updatedIsland,
      ));
    } else {
      emit(currentState.copyWith(
        visitedIslandIds: event.visitedIds,
        wishlistedIslandIds: event.wishlistedIds,
      ));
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

    if (currentState is IslandPreviewActive &&
        currentState.selectedIsland.id == event.featureId) {
      return;
    }

    if (currentState is IslandPreviewActive) {
      await _mapManager?.clearHighlight();
    }

    final island = IslandSummary.fromGeoJsonProperties(
      id: event.featureId,
      properties: event.properties,
      isVisited: currentState.visitedIslandIds.contains(event.featureId),
      isWishlisted: currentState.wishlistedIslandIds.contains(event.featureId),
    );

    await _mapManager?.flyToIslandBounds(
      event.featureId,
      padding: MbxEdgeInsets(top: 56, left: 56, bottom: 56, right: 56),
    );

    await _mapManager?.highlightIsland(event.featureId);

    emit(
      IslandPreviewActive(
        visitedIslandIds: currentState.visitedIslandIds,
        wishlistedIslandIds: currentState.wishlistedIslandIds,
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
        wishlistedIslandIds: currentState.wishlistedIslandIds,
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
    final updatedVisited = Set<String>.from(currentState.visitedIslandIds);
    wasVisited
        ? updatedVisited.remove(event.islandId)
        : updatedVisited.add(event.islandId);

    await _mapManager?.patchIslandVisited(
      islandId: event.islandId,
      visited: !wasVisited,
    );
    _pendingVisitedIds = updatedVisited;

    if (currentState is IslandPreviewActive) {
      final updatedIsland = currentState.selectedIsland.id == event.islandId
          ? currentState.selectedIsland.copyWith(isVisited: !wasVisited)
          : currentState.selectedIsland;
      emit(currentState.copyWith(
        visitedIslandIds: updatedVisited,
        selectedIsland: updatedIsland,
      ));
    } else {
      emit(currentState.copyWith(visitedIslandIds: updatedVisited));
    }

    _persistVisitedToggle(
      islandId: event.islandId,
      wasVisited: wasVisited,
    );
  }

  Future<void> _onIslandWishlistToggled(
    IslandWishlistToggled event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    final wasWishlisted =
        currentState.wishlistedIslandIds.contains(event.islandId);
    final updatedWishlisted = Set<String>.from(currentState.wishlistedIslandIds);
    wasWishlisted
        ? updatedWishlisted.remove(event.islandId)
        : updatedWishlisted.add(event.islandId);

    await _mapManager?.patchIslandWishlisted(
      islandId: event.islandId,
      wishlisted: !wasWishlisted,
    );
    _pendingWishlistedIds = updatedWishlisted;

    if (currentState is IslandPreviewActive) {
      final updatedIsland = currentState.selectedIsland.id == event.islandId
          ? currentState.selectedIsland.copyWith(isWishlisted: !wasWishlisted)
          : currentState.selectedIsland;
      emit(currentState.copyWith(
        wishlistedIslandIds: updatedWishlisted,
        selectedIsland: updatedIsland,
      ));
    } else {
      emit(currentState.copyWith(wishlistedIslandIds: updatedWishlisted));
    }

    _persistWishlistToggle(
      islandId: event.islandId,
      wasWishlisted: wasWishlisted,
    );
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
    emit(currentState.copyWith(annotations: event.annotations));
  }

  Future<void> _onPlaceAnnotationsCleared(
    PlaceAnnotationsCleared event,
    Emitter<MapState> emit,
  ) async {
    final currentState = state;
    if (currentState is! MapLoadSuccess) return;

    await _mapManager?.clearPlaceAnnotations();
    emit(currentState.copyWith(annotations: const []));
  }

  // endregion

  // region — Camera / style

  Future<void> _onMapCameraIdle(
    MapCameraIdle event,
    Emitter<MapState> emit,
  ) async {
    // Intentionally a no-op.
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

    // Style swap destroys all custom sources/layers — rebuild with current state.
    if (_rawGeoJson != null) {
      final rebuilt = await compute(
        _mergeIslandFlags,
        _MergeInput(
          geoJson: _rawGeoJson!,
          visitedIds: currentState.visitedIslandIds,
          wishlistedIds: currentState.wishlistedIslandIds,
        ),
      );
      _pendingGeoJson = rebuilt;
      await _mapManager?.loadAndDrawIslands(rebuilt);
    } else if (_pendingGeoJson != null) {
      await _mapManager?.loadAndDrawIslands(_pendingGeoJson!);
    }

    if (currentState.annotations.isNotEmpty) {
      await _mapManager?.drawAllPlaceAnnotations(currentState.annotations);
    }

    if (currentState is IslandPreviewActive) {
      await _mapManager?.highlightIsland(currentState.selectedIsland.id);
      emit(currentState.copyWith(currentStyleUri: event.styleUri));
    } else {
      emit(currentState.copyWith(currentStyleUri: event.styleUri));
    }
  }

  // endregion

  // ── Private helpers ──────────────────────────────────────────────────────────

  void _subscribeToAuthAndUserStreams() {
    // Handle cold starts where FirebaseAuth hydrates currentUser asynchronously.
    _authStateSubscription = _authRepository.authStateChanges.listen(
      (firebaseUser) => _bindUserStream(firebaseUser?.uid),
      onError: (Object e) =>
          debugPrint('[MapBloc] Auth stream error: $e'),
    );

    _bindUserStream(_authRepository.currentUser?.uid);
  }

  void _bindUserStream(String? userId) {
    if (_subscribedUserId == userId) return;
    _subscribedUserId = userId;

    _userStreamSubscription?.cancel();
    _userStreamSubscription = null;

    if (userId == null) {
      _initialUserDataLoaded = true; // no user → bootstrap with empty island IDs
      return;
    }

    _userStreamSubscription = _authRepository.userStream(userId).listen(
      (user) => add(UserIslandIdsRefreshed(
        visitedIds: user.visitedIslandIds.toSet(),
        wishlistedIds: user.wishlistedIslandIds.toSet(),
      )),
      onError: (Object e) =>
          debugPrint('[MapBloc] User stream error: $e'),
    );
  }

  Future<void> _tryBootstrapMap(Emitter<MapState> emit) async {
    if (!_isMapControllerReady) return;
    if (!_initialUserDataLoaded) return;
    if (_pendingGeoJson == null) return;
    if (state is MapLoadSuccess) return;

    emit(MapLoadSuccess(
      visitedIslandIds: _pendingVisitedIds,
      wishlistedIslandIds: _pendingWishlistedIds,
    ));

    await _mapManager?.loadAndDrawIslands(_pendingGeoJson!);
  }

  void _persistVisitedToggle({
    required String islandId,
    required bool wasVisited,
  }) {
    final userId = _authRepository.currentUser?.uid;
    if (userId == null) return;

    final future = wasVisited
        ? _islandRepository.removeVisitedIsland(
            userId: userId, islandId: islandId)
        : _islandRepository.addVisitedIsland(
            userId: userId, islandId: islandId);

    future.catchError(
      (Object e) => debugPrint('[MapBloc] Failed to persist visited toggle: $e'),
    );
  }

  void _persistWishlistToggle({
    required String islandId,
    required bool wasWishlisted,
  }) {
    final userId = _authRepository.currentUser?.uid;
    if (userId == null) return;

    final future = wasWishlisted
        ? _islandRepository.removeWishlistedIsland(
            userId: userId, islandId: islandId)
        : _islandRepository.addWishlistedIsland(
            userId: userId, islandId: islandId);

    future.catchError(
      (Object e) =>
          debugPrint('[MapBloc] Failed to persist wishlist toggle: $e'),
    );
  }
}

// ── Isolate helpers (top-level for compute()) ────────────────────────────────

class _MergeInput {
  const _MergeInput({
    required this.geoJson,
    required this.visitedIds,
    required this.wishlistedIds,
  });

  final String geoJson;
  final Set<String> visitedIds;
  final Set<String> wishlistedIds;
}

/// Injects `"visited"` and `"wishlisted"` boolean flags into each feature's
/// property map so that Mapbox fill-color/opacity expressions can read them.
/// Runs in a separate isolate via [compute].
String _mergeIslandFlags(_MergeInput input) {
  final decoded = jsonDecode(input.geoJson) as Map<String, dynamic>;
  final features = (decoded['features'] as List).cast<Map<String, dynamic>>();

  for (final feature in features) {
    final props = Map<String, dynamic>.from(
      feature['properties'] as Map? ?? {},
    );
    final id = (props['id'] ?? props['@id'] ?? feature['id'] ?? '').toString();
    if (id.isNotEmpty) {
      // Canonicalize for style expressions and later patch lookups.
      props['id'] = id;
    }
    props['visited'] = input.visitedIds.contains(id);
    props['wishlisted'] = input.wishlistedIds.contains(id);
    feature['properties'] = props;
  }

  return jsonEncode(decoded);
}

part of 'map_bloc.dart';

sealed class MapEvent extends Equatable {
  const MapEvent();

  @override
  List<Object?> get props => [];
}

// ── Lifecycle ────────────────────────────────────────────────────────────────

/// Fires once on screen init. Transitions MapInitial → MapLoadInProgress.
/// The caller (screen or repository) is responsible for subsequently adding
/// [IslandsGeoJsonLoaded] once the asset/cache string is resolved.
final class MapLoadInitialized extends MapEvent {
  const MapLoadInitialized();
}

/// Mapbox widget created — controller now available.
final class MapCreated extends MapEvent {
  const MapCreated(this.controller);

  final MapboxMap controller;

  @override
  List<Object?> get props => [controller];
}

// ── Data ─────────────────────────────────────────────────────────────────────

/// GeoJSON FeatureCollection string ready (from cache, asset, or network),
/// plus the current set of visited island IDs from local storage / Firestore.
/// The merge of `visited` flags into GeoJSON properties happens in an isolate
/// inside the bloc before the data reaches the controller manager.
final class IslandsGeoJsonLoaded extends MapEvent {
  const IslandsGeoJsonLoaded({required this.geoJson, required this.visitedIds});

  final String geoJson;
  final Set<String> visitedIds;

  @override
  List<Object?> get props => [geoJson, visitedIds];
}

/// Visited IDs changed externally (e.g. Firestore listener) while the map is
/// already bootstrapped. Triggers a surgical feature-state patch for each
/// changed ID rather than a full reload.
final class VisitedIdsRefreshed extends MapEvent {
  const VisitedIdsRefreshed(this.visitedIds);

  final Set<String> visitedIds;

  @override
  List<Object?> get props => [visitedIds];
}

// ── Island interaction ───────────────────────────────────────────────────────

/// Fired by the manager's `onIslandTappedCallback`. [featureId] is the raw
/// OSM relation string (e.g. "relation/2853086"); [properties] is the full
/// JSON properties map from the tapped feature — used to build [IslandSummary]
/// without needing a separate lookup table.
final class IslandFeatureTapped extends MapEvent {
  const IslandFeatureTapped({
    required this.featureId,
    required this.properties,
  });

  final String featureId;
  final Map<String, dynamic> properties;

  @override
  List<Object?> get props => [featureId, properties];
}

/// Bottom sheet / preview dismissed (back-button, drag-down, or background tap).
final class IslandPreviewDismissed extends MapEvent {
  const IslandPreviewDismissed();
}

/// Toggle the visited state of a single island. Causes a surgical
/// feature-state patch via [IslandMapControllerManager.patchIslandVisited].
final class IslandVisitedToggled extends MapEvent {
  const IslandVisitedToggled(this.islandId);

  final String islandId;

  @override
  List<Object?> get props => [islandId];
}

/// Fly camera to fit the bounds of [islandId]. The manager resolves the bounds
/// from the cached GeoJSON geometry; padding accounts for a bottom sheet.
final class FlyToIsland extends MapEvent {
  const FlyToIsland(this.islandId);

  final String islandId;

  @override
  List<Object?> get props => [islandId];
}

// ── Annotations ──────────────────────────────────────────────────────────────

/// Replace the entire set of place/location annotations on the map.
/// Pass an empty list to remove all without clearing the state field.
final class PlaceAnnotationsUpdated extends MapEvent {
  const PlaceAnnotationsUpdated(this.annotations);

  final List<PlaceAnnotation> annotations;

  @override
  List<Object?> get props => [annotations];
}

/// Remove all place annotations from the map and the state.
final class PlaceAnnotationsCleared extends MapEvent {
  const PlaceAnnotationsCleared();
}

// ── Camera / style ───────────────────────────────────────────────────────────

/// Camera finished moving. Used for LOD (Level-of-Detail) GeoJSON swaps:
/// swap to a simplified geometry asset at low zoom, full-res at high zoom.
/// Debounced inside the handler — rapid idle events do not cause repeated reloads.
final class MapCameraIdle extends MapEvent {
  const MapCameraIdle();
}

/// Map widget is no longer visible (tab switch, pop, etc.).
/// Dismisses any active preview so state stays consistent.
final class MapUnfocused extends MapEvent {
  const MapUnfocused();
}

/// Swap the Mapbox style URI (e.g. Streets → Satellite).
/// Triggers a full layer re-draw since style changes destroy all custom layers.
final class UpdateMapStyle extends MapEvent {
  const UpdateMapStyle(this.styleUri);

  final String styleUri;

  @override
  List<Object?> get props => [styleUri];
}

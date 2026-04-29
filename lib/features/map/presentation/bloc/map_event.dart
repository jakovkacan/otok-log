part of 'map_bloc.dart';

sealed class MapEvent extends Equatable {
  const MapEvent();

  @override
  List<Object?> get props => [];
}

// ── Lifecycle ────────────────────────────────────────────────────────────────

/// Fires once on screen init. Transitions MapInitial → MapLoadInProgress.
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

/// GeoJSON FeatureCollection string ready (from cache, asset, or network).
/// Visited/wishlisted flags come from the user stream via [UserIslandIdsRefreshed].
final class IslandsGeoJsonLoaded extends MapEvent {
  const IslandsGeoJsonLoaded({required this.geoJson});

  final String geoJson;

  @override
  List<Object?> get props => [geoJson];
}

/// Visited and wishlisted IDs changed (Firestore user-document listener).
/// Pre-bootstrap: updates pending IDs used in the initial GeoJSON merge.
/// Post-bootstrap: triggers surgical GeoJSON source-data patches for each changed ID.
final class UserIslandIdsRefreshed extends MapEvent {
  const UserIslandIdsRefreshed({
    required this.visitedIds,
    required this.wishlistedIds,
  });

  final Set<String> visitedIds;
  final Set<String> wishlistedIds;

  @override
  List<Object?> get props => [visitedIds, wishlistedIds];
}

// ── Island interaction ───────────────────────────────────────────────────────

/// Fired by the manager's `onIslandTappedCallback`.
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

/// Bottom sheet / preview dismissed.
final class IslandPreviewDismissed extends MapEvent {
  const IslandPreviewDismissed();
}

/// Toggle the visited state of a single island. Optimistically updates state
/// and persists to Firestore; the user-document stream confirms asynchronously.
final class IslandVisitedToggled extends MapEvent {
  const IslandVisitedToggled(this.islandId);

  final String islandId;

  @override
  List<Object?> get props => [islandId];
}

/// Toggle the wishlisted state of a single island. Same optimistic pattern
/// as [IslandVisitedToggled].
final class IslandWishlistToggled extends MapEvent {
  const IslandWishlistToggled(this.islandId);

  final String islandId;

  @override
  List<Object?> get props => [islandId];
}

/// Fly camera to fit the bounds of [islandId].
final class FlyToIsland extends MapEvent {
  const FlyToIsland(this.islandId);

  final String islandId;

  @override
  List<Object?> get props => [islandId];
}

// ── Annotations ──────────────────────────────────────────────────────────────

/// Replace the entire set of place/location annotations on the map.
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

/// Camera finished moving.
final class MapCameraIdle extends MapEvent {
  const MapCameraIdle();
}

/// Map widget is no longer visible (tab switch, pop, etc.).
final class MapUnfocused extends MapEvent {
  const MapUnfocused();
}

/// Swap the Mapbox style URI (e.g. Streets → Satellite).
final class UpdateMapStyle extends MapEvent {
  const UpdateMapStyle(this.styleUri);

  final String styleUri;

  @override
  List<Object?> get props => [styleUri];
}

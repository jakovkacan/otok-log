part of 'map_bloc.dart';

sealed class MapState extends Equatable {
  const MapState();

  @override
  List<Object?> get props => [];
}

// ── Pre-success ──────────────────────────────────────────────────────────────

/// Initial state. Nothing has been requested yet.
final class MapInitial extends MapState {
  const MapInitial();
}

/// GeoJSON loading / controller setup in progress.
final class MapLoadInProgress extends MapState {
  const MapLoadInProgress();
}

/// Unrecoverable failure during bootstrap (e.g. bad asset path).
final class MapLoadFailure extends MapState {
  const MapLoadFailure({required this.error});

  final String error;

  @override
  List<Object?> get props => [error];
}

// ── Success ───────────────────────────────────────────────────────────────────

/// Islands drawn, map fully interactive.
/// This is the base "idle" success state. All other active states extend it
/// so that BlocBuilder can safely cast to MapLoadSuccess for shared fields
/// (e.g. visitedIslandIds, annotations) without checking every subtype.
class MapLoadSuccess extends MapState {
  const MapLoadSuccess({
    required this.visitedIslandIds,
    required this.wishlistedIslandIds,
    this.annotations = const [],
    this.currentStyleUri,
  });

  final Set<String> visitedIslandIds;
  final Set<String> wishlistedIslandIds;

  /// Currently rendered place/location annotations.
  final List<PlaceAnnotation> annotations;

  /// The active Mapbox style URI, or null if the default was never changed.
  final String? currentStyleUri;

  MapLoadSuccess copyWith({
    Set<String>? visitedIslandIds,
    Set<String>? wishlistedIslandIds,
    List<PlaceAnnotation>? annotations,
    String? currentStyleUri,
  }) {
    return MapLoadSuccess(
      visitedIslandIds: visitedIslandIds ?? this.visitedIslandIds,
      wishlistedIslandIds: wishlistedIslandIds ?? this.wishlistedIslandIds,
      annotations: annotations ?? this.annotations,
      currentStyleUri: currentStyleUri ?? this.currentStyleUri,
    );
  }

  @override
  List<Object?> get props => [
    visitedIslandIds,
    wishlistedIslandIds,
    annotations,
    currentStyleUri,
  ];
}

/// An island polygon was tapped. The bottom sheet is showing.
/// Extends [MapLoadSuccess] so existing BlocBuilders that check
/// `state is MapLoadSuccess` automatically receive this state too.
final class IslandPreviewActive extends MapLoadSuccess {
  const IslandPreviewActive({
    required super.visitedIslandIds,
    required super.wishlistedIslandIds,
    required this.selectedIsland,
    super.annotations,
    super.currentStyleUri,
  });

  final IslandSummary selectedIsland;

  @override
  IslandPreviewActive copyWith({
    Set<String>? visitedIslandIds,
    Set<String>? wishlistedIslandIds,
    List<PlaceAnnotation>? annotations,
    String? currentStyleUri,
    IslandSummary? selectedIsland,
  }) {
    return IslandPreviewActive(
      visitedIslandIds: visitedIslandIds ?? this.visitedIslandIds,
      wishlistedIslandIds: wishlistedIslandIds ?? this.wishlistedIslandIds,
      annotations: annotations ?? this.annotations,
      currentStyleUri: currentStyleUri ?? this.currentStyleUri,
      selectedIsland: selectedIsland ?? this.selectedIsland,
    );
  }

  @override
  List<Object?> get props => [...super.props, selectedIsland];
}

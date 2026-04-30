part of 'explore_bloc.dart';

sealed class ExploreEvent extends Equatable {
  const ExploreEvent();
}

final class ExploreLoadRequested extends ExploreEvent {
  const ExploreLoadRequested();

  @override
  List<Object?> get props => [];
}

final class ExploreVisitedToggled extends ExploreEvent {
  const ExploreVisitedToggled({
    required this.islandId,
    required this.isVisited,
  });

  final String islandId;
  final bool isVisited;

  @override
  List<Object?> get props => [islandId, isVisited];
}

final class ExploreWishlistedToggled extends ExploreEvent {
  const ExploreWishlistedToggled({
    required this.islandId,
    required this.isWishlisted,
  });

  final String islandId;
  final bool isWishlisted;

  @override
  List<Object?> get props => [islandId, isWishlisted];
}

final class ExploreSearchQueryChanged extends ExploreEvent {
  const ExploreSearchQueryChanged({required this.query});

  final String query;

  @override
  List<Object?> get props => [query];
}


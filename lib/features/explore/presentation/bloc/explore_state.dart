part of 'explore_bloc.dart';

sealed class ExploreState extends Equatable {
  const ExploreState();
}

final class ExploreInitial extends ExploreState {
  const ExploreInitial();

  @override
  List<Object?> get props => [];
}

final class ExploreLoadInProgress extends ExploreState {
  const ExploreLoadInProgress();

  @override
  List<Object?> get props => [];
}

final class ExploreLoadSuccess extends ExploreState {
  const ExploreLoadSuccess({
    required this.featured,
    required this.allIslands,
  });

  final List<IslandSummary> featured;
  final List<IslandSummary> allIslands;

  @override
  List<Object?> get props => [featured, allIslands];
}

final class ExploreLoadFailure extends ExploreState {
  const ExploreLoadFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}

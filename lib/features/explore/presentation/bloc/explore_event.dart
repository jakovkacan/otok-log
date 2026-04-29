part of 'explore_bloc.dart';

sealed class ExploreEvent extends Equatable {
  const ExploreEvent();
}

final class ExploreLoadRequested extends ExploreEvent {
  const ExploreLoadRequested();

  @override
  List<Object?> get props => [];
}

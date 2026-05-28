part of 'passport_bloc.dart';

sealed class PassportState extends Equatable {
  const PassportState();
}

final class PassportInitial extends PassportState {
  const PassportInitial();

  @override
  List<Object?> get props => [];
}

final class PassportLoadInProgress extends PassportState {
  const PassportLoadInProgress();

  @override
  List<Object?> get props => [];
}

final class PassportLoadSuccess extends PassportState {
  const PassportLoadSuccess({
    required this.user,
    required this.visitedIslands,
  });

  final User user;
  final List<IslandSummary> visitedIslands;

  @override
  List<Object?> get props => [user, visitedIslands];
}

final class PassportLoadFailure extends PassportState {
  const PassportLoadFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}

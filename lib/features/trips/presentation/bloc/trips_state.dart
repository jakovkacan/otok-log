part of 'trips_bloc.dart';

sealed class TripsState extends Equatable {
  const TripsState();

  @override
  List<Object?> get props => [];
}

final class TripsInitial extends TripsState {
  const TripsInitial();
}

final class TripsLoadInProgress extends TripsState {
  const TripsLoadInProgress();
}

final class TripsLoadSuccess extends TripsState {
  const TripsLoadSuccess({required this.trips});

  final List<Trip> trips;

  @override
  List<Object?> get props => [trips];
}

final class TripsLoadFailure extends TripsState {
  const TripsLoadFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}

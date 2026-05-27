part of 'trips_bloc.dart';

sealed class TripsEvent extends Equatable {
  const TripsEvent();

  @override
  List<Object?> get props => [];
}

final class TripsLoadRequested extends TripsEvent {
  const TripsLoadRequested();
}

final class TripCreated extends TripsEvent {
  const TripCreated({
    required this.name,
    this.description,
    this.startDate,
    this.endDate,
  });

  final String name;
  final String? description;
  final DateTime? startDate;
  final DateTime? endDate;

  @override
  List<Object?> get props => [name, description, startDate, endDate];
}

final class TripUpdated extends TripsEvent {
  const TripUpdated({
    required this.trip,
    required this.name,
    this.description,
    this.startDate,
    this.endDate,
  });

  final Trip trip;
  final String name;
  final String? description;
  final DateTime? startDate;
  final DateTime? endDate;

  @override
  List<Object?> get props => [trip, name, description, startDate, endDate];
}

final class TripDeleted extends TripsEvent {
  const TripDeleted({required this.tripId});

  final String tripId;

  @override
  List<Object?> get props => [tripId];
}

final class TripIslandAdded extends TripsEvent {
  const TripIslandAdded({required this.tripId, required this.islandId});

  final String tripId;
  final String islandId;

  @override
  List<Object?> get props => [tripId, islandId];
}

final class TripIslandRemoved extends TripsEvent {
  const TripIslandRemoved({required this.tripId, required this.islandId});

  final String tripId;
  final String islandId;

  @override
  List<Object?> get props => [tripId, islandId];
}

final class _TripsStreamUpdated extends TripsEvent {
  const _TripsStreamUpdated({required this.trips});

  final List<Trip> trips;

  @override
  List<Object?> get props => [trips];
}

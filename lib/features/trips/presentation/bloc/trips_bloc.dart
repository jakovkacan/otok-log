import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:otoklog/features/trips/domain/entities/trip.dart';
import 'package:otoklog/features/trips/domain/repositories/trip_repository.dart';

part 'trips_event.dart';
part 'trips_state.dart';

class TripsBloc extends Bloc<TripsEvent, TripsState> {
  TripsBloc({
    required AuthRepository authRepository,
    required TripRepository tripRepository,
  })  : _authRepository = authRepository,
        _tripRepository = tripRepository,
        super(const TripsInitial()) {
    on<TripsLoadRequested>(_onTripsLoadRequested);
    on<TripCreated>(_onTripCreated);
    on<TripUpdated>(_onTripUpdated);
    on<TripDeleted>(_onTripDeleted);
    on<TripIslandAdded>(_onTripIslandAdded);
    on<TripIslandRemoved>(_onTripIslandRemoved);
    on<_TripsStreamUpdated>(_onTripsStreamUpdated);
  }

  final AuthRepository _authRepository;
  final TripRepository _tripRepository;
  StreamSubscription<List<Trip>>? _tripsSubscription;

  String? get _userId => _authRepository.currentUser?.uid;

  Future<void> _onTripsLoadRequested(
    TripsLoadRequested event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) {
      emit(const TripsLoadFailure(message: 'Not authenticated'));
      return;
    }

    emit(const TripsLoadInProgress());

    await _tripsSubscription?.cancel();
    _tripsSubscription = _tripRepository
        .tripsStream(userId)
        .listen(
          (trips) => add(_TripsStreamUpdated(trips: trips)),
          onError: (_) => add(const _TripsStreamUpdated(trips: [])),
        );
  }

  void _onTripsStreamUpdated(
    _TripsStreamUpdated event,
    Emitter<TripsState> emit,
  ) {
    emit(TripsLoadSuccess(trips: event.trips));
  }

  Future<void> _onTripCreated(
    TripCreated event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;

    final trip = Trip.create(
      name: event.name,
      description: event.description,
      startDate: event.startDate,
      endDate: event.endDate,
    );
    await _tripRepository.createTrip(userId: userId, trip: trip);
  }

  Future<void> _onTripUpdated(
    TripUpdated event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;

    final updated = event.trip.copyWith(
      name: event.name,
      description: event.description,
      startDate: event.startDate,
      endDate: event.endDate,
      updatedAt: DateTime.now(),
    );
    await _tripRepository.updateTrip(userId: userId, trip: updated);
  }

  Future<void> _onTripDeleted(
    TripDeleted event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;

    await _tripRepository.deleteTrip(userId: userId, tripId: event.tripId);
  }

  Future<void> _onTripIslandAdded(
    TripIslandAdded event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;

    await _tripRepository.addIslandToTrip(
      userId: userId,
      tripId: event.tripId,
      islandId: event.islandId,
    );
  }

  Future<void> _onTripIslandRemoved(
    TripIslandRemoved event,
    Emitter<TripsState> emit,
  ) async {
    final userId = _userId;
    if (userId == null) return;

    await _tripRepository.removeIslandFromTrip(
      userId: userId,
      tripId: event.tripId,
      islandId: event.islandId,
    );
  }

  @override
  Future<void> close() {
    _tripsSubscription?.cancel();
    return super.close();
  }
}

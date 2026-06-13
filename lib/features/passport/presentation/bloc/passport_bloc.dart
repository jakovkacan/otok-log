import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/features/auth/domain/entities/user.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';

part 'passport_event.dart';
part 'passport_state.dart';

class PassportBloc extends Bloc<PassportEvent, PassportState> {
  final AuthRepository _authRepository;
  final GeoJsonIslandIndex _geoJsonIndex;

  StreamSubscription<User>? _userSubscription;

  PassportBloc({
    required AuthRepository authRepository,
    required GeoJsonIslandIndex geoJsonIndex,
  })  : _authRepository = authRepository,
        _geoJsonIndex = geoJsonIndex,
        super(const PassportInitial()) {
    on<PassportLoadRequested>(_onLoadRequested);
    on<_PassportUserUpdated>(_onUserUpdated);
  }

  Future<void> _onLoadRequested(
    PassportLoadRequested event,
    Emitter<PassportState> emit,
  ) async {
    final uid = _authRepository.currentUser?.uid;
    if (uid == null) {
      emit(const PassportLoadFailure(message: 'Not authenticated'));
      return;
    }

    emit(const PassportLoadInProgress());

    await _userSubscription?.cancel();
    _userSubscription = _authRepository.userStream(uid).listen(
      (user) => add(_PassportUserUpdated(user: user)),
      onError: (e) => emit(PassportLoadFailure(message: e.toString())),
    );
  }

  void _onUserUpdated(
    _PassportUserUpdated event,
    Emitter<PassportState> emit,
  ) {
    final visited = _resolveVisitedIslands(event.user.visitedIslandIds);
    emit(PassportLoadSuccess(
      user: event.user,
      visitedIslands: visited,
      totalIslandCount: _geoJsonIndex.totalIslandCount,
      totalInhabitedCount: _geoJsonIndex.totalInhabitedCount,
    ));
  }

  /// Resolves each canonical GeoJSON ID in [visitedIds] to an [IslandSummary]
  /// by looking it up directly in the in-memory GeoJSON index.
  List<IslandSummary> _resolveVisitedIslands(List<String> visitedIds) {
    final result = <IslandSummary>[];
    for (final id in visitedIds) {
      final fc = _geoJsonIndex.featureCollectionForIslandId(id);
      if (fc == null) continue;
      final features = fc['features'] as List?;
      if (features == null || features.isEmpty) continue;
      final feature = features.first as Map<String, dynamic>;
      final props = (feature['properties'] as Map<String, dynamic>?) ?? {};
      result.add(IslandSummary.fromGeoJsonProperties(
        id: id,
        properties: props,
        isVisited: true,
      ));
    }
    result.sort((a, b) => a.name.compareTo(b.name));
    return result;
  }

  @override
  Future<void> close() {
    _userSubscription?.cancel();
    return super.close();
  }
}

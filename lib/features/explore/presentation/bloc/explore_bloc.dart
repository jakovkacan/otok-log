import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';

part 'explore_event.dart';
part 'explore_state.dart';

class ExploreBloc extends Bloc<ExploreEvent, ExploreState> {
  final AuthRepository _authRepository;
  final IslandRepository _islandRepository;

  ExploreBloc({
    required AuthRepository authRepository,
    required IslandRepository islandRepository,
  })  : _authRepository = authRepository,
        _islandRepository = islandRepository,
        super(const ExploreInitial()) {
    on<ExploreLoadRequested>(_onExploreLoadRequested);
    on<ExploreVisitedToggled>(_onExploreVisitedToggled);
    on<ExploreWishlistedToggled>(_onExploreWishlistedToggled);
  }

  Future<void> _onExploreLoadRequested(
    ExploreLoadRequested event,
    Emitter<ExploreState> emit,
  ) async {
    emit(const ExploreLoadInProgress());
    try {
      final islands = await _islandRepository.getIslands();

      final featured = islands.where((i) => (i.population ?? 0) > 0).toList()
        ..sort((a, b) => (b.population ?? 0).compareTo(a.population ?? 0));

      final allSorted = List<IslandSummary>.from(islands)
        ..sort((a, b) => a.name.compareTo(b.name));

      emit(ExploreLoadSuccess(
        featured: featured.take(25).toList(),
        allIslands: allSorted,
      ));
    } catch (e) {
      emit(ExploreLoadFailure(message: e.toString()));
    }
  }

  Future<void> _onExploreVisitedToggled(
    ExploreVisitedToggled event,
    Emitter<ExploreState> emit,
  ) async {
    final userId = _authRepository.currentUser?.uid;
    if (userId == null) return;

    if (event.isVisited) {
      await _islandRepository.removeVisitedIsland(
        userId: userId,
        islandId: event.islandId,
      );
    } else {
      await _islandRepository.addVisitedIsland(
        userId: userId,
        islandId: event.islandId,
      );
    }
  }

  Future<void> _onExploreWishlistedToggled(
    ExploreWishlistedToggled event,
    Emitter<ExploreState> emit,
  ) async {
    final userId = _authRepository.currentUser?.uid;
    if (userId == null) return;

    if (event.isWishlisted) {
      await _islandRepository.removeWishlistedIsland(
        userId: userId,
        islandId: event.islandId,
      );
    } else {
      await _islandRepository.addWishlistedIsland(
        userId: userId,
        islandId: event.islandId,
      );
    }
  }
}

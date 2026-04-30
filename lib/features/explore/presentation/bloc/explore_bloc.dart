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

  List<IslandSummary> _allIslands = [];
  List<IslandSummary> _featured = [];

  ExploreBloc({
    required AuthRepository authRepository,
    required IslandRepository islandRepository,
  })  : _authRepository = authRepository,
        _islandRepository = islandRepository,
        super(const ExploreInitial()) {
    on<ExploreLoadRequested>(_onExploreLoadRequested);
    on<ExploreVisitedToggled>(_onExploreVisitedToggled);
    on<ExploreWishlistedToggled>(_onExploreWishlistedToggled);
    on<ExploreSearchQueryChanged>(_onSearchQueryChanged);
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

      _featured = featured.take(25).toList();
      _allIslands = allSorted;

      emit(ExploreLoadSuccess(
        featured: _featured,
        allIslands: _allIslands,
        filteredIslands: _allIslands,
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

  void _onSearchQueryChanged(
    ExploreSearchQueryChanged event,
    Emitter<ExploreState> emit,
  ) {
    if (state is! ExploreLoadSuccess) return;
    final q = event.query.toLowerCase().trim();
    final filtered = q.isEmpty
        ? _allIslands
        : _allIslands.where((island) {
            return island.name.toLowerCase().contains(q) ||
                (island.nameEn?.toLowerCase().contains(q) ?? false) ||
                (island.nameIt?.toLowerCase().contains(q) ?? false) ||
                (island.nameLa?.toLowerCase().contains(q) ?? false);
          }).toList();
    emit(ExploreLoadSuccess(
      featured: _featured,
      allIslands: _allIslands,
      filteredIslands: filtered,
      query: event.query,
    ));
  }
}

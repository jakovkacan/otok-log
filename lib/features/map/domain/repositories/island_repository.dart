import 'package:otoklog/features/map/domain/entities/island_summary.dart';

abstract class IslandRepository {
  Future<List<IslandSummary>> getIslands();

  Future<void> addVisitedIsland({
    required String userId,
    required String islandId,
  });

  Future<void> removeVisitedIsland({
    required String userId,
    required String islandId,
  });

  Future<void> addWishlistedIsland({
    required String userId,
    required String islandId,
  });

  Future<void> removeWishlistedIsland({
    required String userId,
    required String islandId,
  });
}

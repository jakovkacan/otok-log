abstract class IslandRepository {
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

import 'package:otoklog/features/trips/domain/entities/trip.dart';

abstract class TripRepository {
  Stream<List<Trip>> tripsStream(String userId);
  Future<void> createTrip({required String userId, required Trip trip});
  Future<void> updateTrip({required String userId, required Trip trip});
  Future<void> deleteTrip({required String userId, required String tripId});
  Future<void> addIslandToTrip({
    required String userId,
    required String tripId,
    required String islandId,
  });
  Future<void> removeIslandFromTrip({
    required String userId,
    required String tripId,
    required String islandId,
  });
}

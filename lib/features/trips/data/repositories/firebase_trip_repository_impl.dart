import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:otoklog/features/trips/domain/entities/trip.dart';
import 'package:otoklog/features/trips/domain/repositories/trip_repository.dart';

class FirebaseTripRepositoryImpl implements TripRepository {
  FirebaseTripRepositoryImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> _trips(String userId) =>
      _firestore.collection('users').doc(userId).collection('trips');

  DocumentReference<Map<String, dynamic>> _tripDoc(
    String userId,
    String tripId,
  ) => _trips(userId).doc(tripId);

  @override
  Stream<List<Trip>> tripsStream(String userId) {
    return _trips(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Trip.fromFirestore(doc.id, doc.data()))
              .toList(),
        );
  }

  @override
  Future<void> createTrip({
    required String userId,
    required Trip trip,
  }) => _tripDoc(userId, trip.id).set(trip.toFirestore());

  @override
  Future<void> updateTrip({
    required String userId,
    required Trip trip,
  }) => _tripDoc(userId, trip.id).update({
    'name': trip.name,
    'description': trip.description ?? FieldValue.delete(),
    'startDate': trip.startDate != null
        ? Timestamp.fromDate(trip.startDate!)
        : FieldValue.delete(),
    'endDate': trip.endDate != null
        ? Timestamp.fromDate(trip.endDate!)
        : FieldValue.delete(),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> deleteTrip({
    required String userId,
    required String tripId,
  }) => _tripDoc(userId, tripId).delete();

  @override
  Future<void> addIslandToTrip({
    required String userId,
    required String tripId,
    required String islandId,
  }) => _tripDoc(userId, tripId).update({
    'islandIds': FieldValue.arrayUnion([islandId]),
    'updatedAt': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> removeIslandFromTrip({
    required String userId,
    required String tripId,
    required String islandId,
  }) => _tripDoc(userId, tripId).update({
    'islandIds': FieldValue.arrayRemove([islandId]),
    'updatedAt': FieldValue.serverTimestamp(),
  });
}

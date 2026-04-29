import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';

class FirebaseIslandRepositoryImpl implements IslandRepository {
  FirebaseIslandRepositoryImpl({required FirebaseFirestore firestore})
      : _firestore = firestore;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String userId) =>
      _firestore.collection('users').doc(userId);

  @override
  Future<void> addVisitedIsland({
    required String userId,
    required String islandId,
  }) =>
      _userDoc(userId).update({
        'visitedIslandIds': FieldValue.arrayUnion([islandId]),
      });

  @override
  Future<void> removeVisitedIsland({
    required String userId,
    required String islandId,
  }) =>
      _userDoc(userId).update({
        'visitedIslandIds': FieldValue.arrayRemove([islandId]),
      });

  @override
  Future<void> addWishlistedIsland({
    required String userId,
    required String islandId,
  }) =>
      _userDoc(userId).update({
        'wishlistedIslandIds': FieldValue.arrayUnion([islandId]),
      });

  @override
  Future<void> removeWishlistedIsland({
    required String userId,
    required String islandId,
  }) =>
      _userDoc(userId).update({
        'wishlistedIslandIds': FieldValue.arrayRemove([islandId]),
      });
}

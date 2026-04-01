import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:rxdart/rxdart.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import 'package:uuid/v4.dart';

import '../../domain/entities/user.dart';

class FirebaseAuthRepositoryImpl implements AuthRepository {
  final firebase.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _firebaseStorage;

  FirebaseAuthRepositoryImpl({
    required firebase.FirebaseAuth firebaseAuth,
    required FirebaseFirestore firestore,
    required FirebaseStorage firebaseStorage,
    required FirebaseMessaging firebaseMessaging,
  }) : _firebaseAuth = firebaseAuth,
       _firestore = firestore,
       _firebaseStorage = firebaseStorage;

  // Helper for accessing the users collection
  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

  @override
  Stream<firebase.User?> get authStateChanges =>
      _firebaseAuth.authStateChanges();

  @override
  firebase.User? get currentUser => _firebaseAuth.currentUser;

  @override
  Stream<User> userStream(String userId) {
    return _usersCollection.doc(userId).snapshots().asyncMap((doc) async {
      final user = User.fromFirestore(doc);
      return user;
    });
  }

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on firebase.FirebaseAuthException {
      // Let the BLoC handle the specific exceptions
      rethrow;
    }
  }

  @override
  Future<void> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final firebaseUser = userCredential.user;
      if (firebaseUser == null) {
        throw Exception("User creation failed, user object is null.");
      }

      await firebaseUser.reload();

      final initialUserData = User.createInitialUserData(email: email);
      await _firestore
          .collection('users')
          .doc(firebaseUser.uid)
          .set(initialUserData);
    } on Exception {
      rethrow;
    }
  }

  @override
  Future<void> completeRegistration({
    required String userId,
    required String displayName,
    File? avatarImage,
  }) async {
    try {
      String? avatarUrl;
      if (avatarImage != null) {
        avatarUrl = await _uploadProfileAvatar(avatarImage, userId);
      }
      // 2. Update user document in Firestore
      final userDocRef = _firestore.collection('users').doc(userId);
      await userDocRef.update({
        'displayName': displayName,
        'avatarUrl': ?avatarUrl,
      });

      // 3. Optionally update the display name in Firebase Auth itself
      final authUser = _firebaseAuth.currentUser;
      if (authUser?.displayName != displayName) {
        await authUser?.updateDisplayName(displayName);
        await authUser?.reload();
      }
    } on firebase.FirebaseException {
      rethrow;
    }
  }

  @override
  Future<void> updateUserProfile({
    required String userId,
    required String displayName,
    String? email,
    File? avatarImage,
  }) async {
    try {
      final authUser = _firebaseAuth.currentUser;
      if (authUser == null || authUser.uid != userId) {
        throw Exception("User not authenticated or mismatch.");
      }

      String? avatarUrl;
      if (avatarImage != null) {
        avatarUrl = await _uploadProfileAvatar(avatarImage, userId);
      }

      // 2. Prepare data for Firestore update
      final Map<String, dynamic> updates = {
        'displayName': displayName,
        'avatarUrl': ?avatarUrl,
        'email': ?email,
      };

      // 3. Update Firestore
      if (updates.isNotEmpty) {
        await _firestore.collection('users').doc(userId).update(updates);
      }

      // 4. Update Firebase Auth display name
      if (authUser.displayName != displayName) {
        await authUser.updateDisplayName(displayName);
      }

      // 5. Update Firebase Auth email if changed
      // Note: This is a sensitive operation and may require re-authentication.
      if (email != null && authUser.email != email) {
        await authUser.verifyBeforeUpdateEmail(email);
      }

      await authUser.reload();
    } on firebase.FirebaseException {
      // Let the BLoC handle specific exceptions
      rethrow;
    }
  }

  @override
  Future<void> signOut() async => await _firebaseAuth.signOut();

  @override
  Future<User> getUserById(String userId) async {
    try {
      final doc = await _usersCollection.doc(userId).get();
      if (!doc.exists) {
        return User.deleted(userId);
      }
      return User.fromFirestore(doc);
    } on FirebaseException catch (e) {
      // Log and rethrow for the BLoC/UI layer to handle
      print("Firebase error fetching user by ID: ${e.message}");
      rethrow;
    }
  }

  @override
  Future<List<User>> getUsersByIds(List<String> userIds) async {
    if (userIds.isEmpty) {
      return [];
    }

    // Filter out empty strings to prevent Firestore document ID validation errors
    final validUserIds = userIds.where((id) => id.isNotEmpty).toList();

    if (validUserIds.isEmpty) {
      return [];
    }

    try {
      // Firestore 'whereIn' queries are limited to 10 items in the list.
      // For a production app with potentially hundreds of participants,
      // you would need to chunk the userIds into lists of 10 and
      // run multiple queries. For now, this handles the simple case.
      if (validUserIds.length > 10) {
        // Simple logging, but in a real app you'd implement chunking.
        print(
          "Warning: Fetching more than 10 users at once, this will fail in Firestore. Implement chunking.",
        );
      }

      final querySnapshot = await _usersCollection
          .where(FieldPath.documentId, whereIn: validUserIds)
          .get();

      final fetchedIds = querySnapshot.docs.map((doc) => doc.id).toSet();

      return [
        ...querySnapshot.docs.map((doc) => User.fromFirestore(doc)),
        ...validUserIds
            .where((id) => !fetchedIds.contains(id))
            .map((id) => User.deleted(id)),
      ];
    } on FirebaseException catch (e) {
      print("Firebase error fetching users by IDs: ${e.message}");
      rethrow;
    }
  }

  @override
  Stream<List<User>> streamUsersByIds(List<String> userIds) {
    if (userIds.isEmpty) return Stream.value([]);

    final streams = userIds.map((id) {
      return _usersCollection
          .doc(id)
          .snapshots()
          .where((snap) => snap.exists)
          .asyncMap((snap) async {
            return User.fromFirestore(snap);
          });
    }).toList();

    return CombineLatestStream.list(streams);
  }

  Future<String?> _uploadProfileAvatar(File avatarFile, String userId) async {
    try {
      final String fileName = Uuid().v4() + p.extension(avatarFile.path);
      final ref = _firebaseStorage
          .ref()
          .child('users')
          .child(userId)
          .child('profile_avatars')
          .child(fileName);

      final uploadTask = await ref.putFile(avatarFile);
      return await uploadTask.ref.getDownloadURL();
    } catch (e) {
      print("Error uploading profile image: $e");
      rethrow;
    }
  }
}

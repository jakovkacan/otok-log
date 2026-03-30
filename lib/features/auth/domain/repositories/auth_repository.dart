import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart' as firebase;

import 'package:otoklog/features/auth/domain/entities/user.dart';

abstract class AuthRepository {
  // Stream to notify of authentication state changes
  Stream<firebase.User?> get authStateChanges;

  Stream<User> userStream(String userId);

  // Sign in with email and password
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  });

  // Create a new user account
  Future<void> createUserWithEmailAndPassword({
    required String email,
    required String password,
  });

  Future<void> completeRegistration({
    required String userId,
    required String name,
    required String username,
    File? profileImage,
  });

  Future<void> updateUserProfile({
    required String userId,
    required String name,
    required String username,
    String? email,
    File? profileImage,
  });

  // Sign out the current user
  Future<void> signOut();

  // Get the current authenticated user
  firebase.User? get currentUser;

  /// Fetches a single user's public-facing data as a [User] object.
  Future<User> getUserById(String userId);

  /// Fetches a list of users' public-facing data as [User] objects.
  ///
  /// Uses a 'whereIn' query for efficiency, fetching up to 10 users at a time.
  Future<List<User>> getUsersByIds(List<String> userIds);

  /// Returns a live stream that re-emits whenever any of the given users' profiles change.
  Stream<List<User>> streamUsersByIds(List<String> userIds);
}

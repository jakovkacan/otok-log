import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/features/auth/domain/enums/user_role.dart';

class User extends Equatable {
  final String id;
  final String? displayName;
  final String email;
  final String? avatarUrl;
  final List<String>? followingUserIds;
  final List<String> visitedIslandIds;
  final List<String> wishlistedIslandIds;
  final DateTime createdAt;
  final UserRole role;

  const User({
    required this.id,
    required this.displayName,
    required this.email,
    this.avatarUrl,
    this.followingUserIds,
    this.visitedIslandIds = const [],
    this.wishlistedIslandIds = const [],
    required this.createdAt,
    required this.role,
  });

  bool get isAdmin => role == UserRole.admin;

  // Factory constructor to create a User from a Firestore document
  factory User.fromFirestore(DocumentSnapshot doc) {
    // Check if the document exists and has data.
    if (!doc.exists || doc.data() == null) {
      // If the document doesn't exist, return a temporary, empty User object.
      // The stream will provide the real data once the document is created.
      return createEmptyUser(id: doc.id, email: 'Loading...');
    }

    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return User(
      id: doc.id,
      displayName: data['displayName'] ?? '',
      email: data['email'] ?? '',
      role: UserRole.values.firstWhere(
        (role) => role.name == data['role'],
        orElse: () => UserRole.user,
      ),
      avatarUrl: data['avatarUrl'],
      followingUserIds: List<String>.from(data['followingUserIds'] ?? []),
      visitedIslandIds: List<String>.from(data['visitedIslandIds'] ?? []),
      wishlistedIslandIds: List<String>.from(data['wishlistedIslandIds'] ?? []),
      createdAt: DateTime.now(),
    );
  }

  // Method to convert User object to a map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'displayName': displayName,
      'email': email,
      'role': role.name,
      'avatarUrl': ?avatarUrl,
      'followingUserIds': ?followingUserIds,
      'createdAt': createdAt,
    };
  }

  // Helper to create an initial user document map
  static Map<String, dynamic> createInitialUserData({required String email}) {
    return {
      'displayName': null,
      'email': email,
      'avatarUrl': null,
      'role': UserRole.user.name,
      'followingUserIds': [],
      'visitedIslandIds': [],
      'wishlistedIslandIds': [],
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static User createEmptyUser({required String id, required String email}) {
    return User(
      id: id,
      displayName: '',
      email: email,
      avatarUrl: null,
      role: UserRole.user,
      followingUserIds: [],
      createdAt: DateTime.now(),
    );
  }

  factory User.deleted(String id) {
    return User(
      id: id,
      displayName: 'Deleted User',
      role: UserRole.user,
      avatarUrl: null,
      followingUserIds: [],
      createdAt: DateTime.now(),
      email: 'deleted@deleted.deleted',
    );
  }

  User copyWith({
    String? displayName,
    String? email,
    UserRole? role,
    String? avatarUrl,
    List<String>? followingUserIds,
    List<String>? visitedIslandIds,
    List<String>? wishlistedIslandIds,
    DateTime? createdAt,
  }) {
    return User(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      followingUserIds: followingUserIds ?? this.followingUserIds,
      visitedIslandIds: visitedIslandIds ?? this.visitedIslandIds,
      wishlistedIslandIds: wishlistedIslandIds ?? this.wishlistedIslandIds,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    displayName,
    email,
    role,
    avatarUrl,
    followingUserIds,
    visitedIslandIds,
    wishlistedIslandIds,
    createdAt,
  ];
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/features/auth/domain/enums/user_role.dart';

class User extends Equatable {
  final String id;
  final String name;
  final String? username;
  final String email;
  final String? profileImageUrl;
  final DateTime createdAt;
  final UserRole role;

  const User({
    required this.id,
    required this.name,
    this.username,
    required this.email,
    this.profileImageUrl,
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
      name: data['name'] ?? '',
      username: data['username'],
      email: data['email'] ?? '',
      role: UserRole.values.firstWhere(
        (role) => role.name == data['role'],
        orElse: () => UserRole.user,
      ),
      profileImageUrl: data['profileImageUrl'],
      createdAt: data['createdAt'].toDate() ?? DateTime.now(),
    );
  }

  // Method to convert User object to a map for Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'email': email,
      'role': role.name,
      'profileImageUrl': ?profileImageUrl,
      'createdAt': createdAt,
    };
  }

  // Helper to create an initial user document map
  static Map<String, dynamic> createInitialUserData({required String email}) {
    return {
      'name': null,
      'email': email,
      'username': null,
      'profileImageUrl': null,
      'role': UserRole.user.name,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  static User createEmptyUser({required String id, required String email}) {
    return User(
      id: id,
      name: '',
      email: email,
      username: null,
      profileImageUrl: null,
      role: UserRole.user,
      createdAt: DateTime.now(),
    );
  }

  factory User.deleted(String id) {
    return User(
      id: id,
      name: 'Deleted User',
      username: null,
      role: UserRole.user,
      profileImageUrl: null,
      createdAt: DateTime.now(),
      email: 'deleted@deleted.deleted',
    );
  }

  User copyWith({
    String? name,
    String? username,
    String? email,
    UserRole? role,
    String? profileImageUrl,
    DateTime? createdAt,
  }) {
    return User(
      id: id,
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    name,
    username,
    email,
    role,
    profileImageUrl,
    createdAt,
  ];
}

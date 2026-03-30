part of 'auth_bloc.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

// Event for when the auth state changes (e.g., on app start or logout)
class AuthStateChanged extends AuthEvent {
  final bool isAuthenticated;
  final User? user; // Make user nullable and optional
  const AuthStateChanged(this.isAuthenticated, {this.user});

  @override
  List<Object?> get props => [isAuthenticated, user];
}

// Event for user-initiated login
class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;

  const AuthLoginRequested({required this.email, required this.password});

  @override
  List<Object> get props => [email, password];
}

// Event for user-initiated registration
class AuthRegisterRequested extends AuthEvent {
  final String email;
  final String password;
  const AuthRegisterRequested({required this.email, required this.password});

  @override
  List<Object> get props => [email, password];
}

class AuthRegistrationCompleted extends AuthEvent {
  final String name;
  final String username;
  final File? profileImage;
  const AuthRegistrationCompleted({
    required this.name,
    required this.username,
    this.profileImage,
  });
  @override
  List<Object?> get props => [name, username, profileImage];
}

class AuthProfileUpdated extends AuthEvent {
  final String name;
  final String username;
  final String? email;
  final File? profileImage;
  const AuthProfileUpdated({
    required this.name,
    required this.username,
    this.email,
    this.profileImage,
  });
  @override
  List<Object?> get props => [name, username, profileImage];
}

class UserUpdated extends AuthEvent {
  final User user;
  const UserUpdated(this.user);

  @override
  List<Object> get props => [user];
}

// Event for user-initiated logout
class AuthLogoutRequested extends AuthEvent {}

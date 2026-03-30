import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';

import '../domain/entities/user.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _authRepository;
  final FlutterSecureStorage _secureStorage;
  StreamSubscription<firebase.User?>? _authSubscription;
  StreamSubscription<User>? _userSubscription;

  AuthBloc({
    required AuthRepository authRepository,
    required FlutterSecureStorage secureStorage,
  }) : _authRepository = authRepository,
       _secureStorage = secureStorage,
       super(AuthInitial()) {
    on<AuthStateChanged>(_onAuthStateChanged);
    on<UserUpdated>(_onUserUpdated);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthRegistrationCompleted>(_onRegistrationCompleted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthProfileUpdated>(_onProfileUpdated);

    _authSubscription = _authRepository.authStateChanges.listen((
      firebaseUser,
    ) async {
      // Cancel any existing user data subscription when auth state changes
      _userSubscription?.cancel();

      if (firebaseUser != null) {
        // If user is logged in, start listening to their document
        _userSubscription = _authRepository.userStream(firebaseUser.uid).listen(
          (user) {
            // Add a new event whenever the user document changes
            add(UserUpdated(user));
          },
        );
      } else {
        // If user is logged out, emit the unauthenticated state
        add(const AuthStateChanged(false));
      }
    });
  }

  // This handler receives updates from the user document stream
  void _onUserUpdated(UserUpdated event, Emitter<AuthState> emit) {
    // The user object is already updated, just pass it to the AuthStateChanged event
    add(AuthStateChanged(true, user: event.user));
  }

  void _onAuthStateChanged(
    AuthStateChanged event,
    Emitter<AuthState> emit,
  ) async {
    if (event.isAuthenticated && event.user != null) {
      // Check if registration is complete
      if (event.user!.username == null || event.user!.username!.isEmpty) {
        emit(AuthRegistrationIncomplete(event.user!));
      } else {
        emit(AuthAuthenticated(event.user!));
      }
    } else {
      await _secureStorage.deleteAll();
      emit(AuthUnauthenticated());
    }
  }

  void _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );
      // authStateChanges stream will handle emitting AuthAuthenticated
    } on firebase.FirebaseAuthException catch (e) {
      emit(AuthFailure(e.message ?? 'Login failed.'));
      emit(AuthUnauthenticated()); // Reset UI from loading
    } catch (e) {
      emit(AuthFailure('An unexpected error occurred.'));
      emit(AuthUnauthenticated());
    }
  }

  void _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    try {
      await _authRepository.createUserWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );
      // The authStateChanges stream will fire, which will fetch the user doc
      // and the _onAuthStateChanged handler will emit AuthRegistrationIncomplete
    } on firebase.FirebaseAuthException catch (e) {
      emit(AuthFailure(e.message ?? 'Registration failed.'));
      emit(AuthUnauthenticated());
    } catch (e) {
      emit(AuthFailure('An unexpected error occurred: ${e.toString()}'));
      emit(AuthUnauthenticated());
    }
  }

  void _onRegistrationCompleted(
    AuthRegistrationCompleted event,
    Emitter<AuthState> emit,
  ) async {
    if (state is AuthRegistrationIncomplete) {
      final currentUserId = (state as AuthRegistrationIncomplete).user.id;
      emit(AuthLoading());
      try {
        await _authRepository.completeRegistration(
          userId: currentUserId,
          name: event.name,
          username: event.username.toLowerCase(),
          profileImage: event.profileImage,
        );
      } on firebase.FirebaseAuthException catch (e) {
        emit(AuthFailure(e.message ?? 'Failed to save details.'));
      } catch (e) {
        emit(AuthFailure('An unexpected error occurred.'));
      }
    }
  }

  void _onProfileUpdated(
    AuthProfileUpdated event,
    Emitter<AuthState> emit,
  ) async {
    final currentState = state;
    if (currentState is AuthAuthenticated) {
      final currentUserId = currentState.user.id;
      emit(AuthChangesLoading(currentState.user));
      try {
        await _authRepository.updateUserProfile(
          userId: currentUserId,
          name: event.name,
          username: event.username.toLowerCase(),
          email: event.email,
          profileImage: event.profileImage,
        );
        // The user stream will automatically emit the updated user,
        // which will trigger _onUserUpdated and then _onAuthStateChanged
        // to emit a new AuthAuthenticated state.
        // A success message is now handled in the UI.
      } on firebase.FirebaseException catch (e) {
        if (e.code == 'requires-recent-login') {
          emit(
            AuthFailure(
              'This is a sensitive operation. Please log out and log back in to change your email.',
            ),
          );
        } else {
          emit(AuthFailure(e.message ?? 'Failed to update profile.'));
        }
        // Re-emit the previous state to stop the loading indicator
        emit(currentState);
      } catch (e) {
        emit(
          AuthFailure('An unexpected error occurred during profile update.'),
        );
        // Re-emit the previous state to stop the loading indicator
        emit(currentState);
      }
    }
  }

  void _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.signOut();
    // authStateChanges stream will handle emitting AuthUnauthenticated
  }

  @override
  Future<void> close() {
    _authSubscription?.cancel();
    _userSubscription?.cancel();
    return super.close();
  }
}

// location_permission_state.dart
part of 'location_permission_bloc.dart';

abstract class LocationPermissionState extends Equatable {
  const LocationPermissionState();

  @override
  List<Object> get props => [];
}

// Initial state, before any permission check
class LocationPermissionInitial extends LocationPermissionState {}

// Permission has been granted
class LocationPermissionGranted extends LocationPermissionState {}

// Permission has been denied by the user (but can be requested again)
class LocationPermissionDenied extends LocationPermissionState {}

// Permission has been permanently denied (user selected "Don't ask again" or denied via settings)
class LocationPermissionPermanentlyDenied extends LocationPermissionState {}

// Permission is restricted (e.g., by parental controls on iOS)
class LocationPermissionRestricted extends LocationPermissionState {}

// Location services are disabled on the device
class LocationServicesDisabled extends LocationPermissionState {}

// Optional: State while checking/requesting permission
class LocationPermissionLoading extends LocationPermissionState {}

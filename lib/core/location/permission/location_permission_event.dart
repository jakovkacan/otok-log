// location_permission_event.dart
part of 'location_permission_bloc.dart';

abstract class LocationPermissionEvent extends Equatable {
  const LocationPermissionEvent();

  @override
  List<Object> get props => [];
}

// Event to check the current location permission status
class CheckLocationPermission extends LocationPermissionEvent {}

// Event to request location permission
class RequestLocationPermission extends LocationPermissionEvent {}

// Event to open app settings so the user can manually change permissions
class OpenAppSettings extends LocationPermissionEvent {}
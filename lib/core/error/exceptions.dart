class LocationException implements Exception {
  final String messageKey;

  LocationException(this.messageKey);

  @override
  String toString() => 'LocationException: $messageKey';
}

class LocationServicesDisabledException extends LocationException {
  LocationServicesDisabledException() : super('errorLocationServicesDisabled');
}

class LocationPermissionDeniedException extends LocationException {
  LocationPermissionDeniedException() : super('errorLocationPermissionDenied');
}

class LocationPermissionDeniedForeverException extends LocationException {
  LocationPermissionDeniedForeverException()
    : super('errorLocationPermissionDeniedForever');
}

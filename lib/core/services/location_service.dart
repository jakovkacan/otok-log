import 'package:otoklog/core/error/exceptions.dart';
import 'package:geolocator/geolocator.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mapbox;

class LocationService {
  bool _isPermissionGranted = false;

  /// Determines the current position of the device.
  ///
  /// When the location services are not enabled or permissions
  /// are denied the `Future` will return an error.
  Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Test if location services are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Location services are not enabled don't continue
      // accessing the position and request users of the
      // App to enable the location services.
      throw LocationServiceDisabledException();
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        // Permissions are denied, next time you could try
        // requesting permissions again (this is also where
        // Android's shouldShowRequestPermissionRationale
        // returned true. According to Android guidelines
        // your App should show an explanatory UI now.
        throw LocationPermissionDeniedException();
      }
    }

    if (permission == LocationPermission.deniedForever) {
      // Permissions are denied forever, handle appropriately.
      throw LocationPermissionDeniedForeverException();
    }

    _isPermissionGranted = true;

    // When we reach here, permissions are granted and we can
    // continue accessing the position of the device.
    // You can also specify accuracy and other parameters here
    final Position position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(accuracy: LocationAccuracy.best),
    );

    final mapbox.Position mapboxPosition = mapbox.Position(
      position.longitude,
      position.latitude,
    );

    return position;
  }

  /// Provides a stream of device position updates.
  ///
  /// Emits [Position] objects as the location changes.
  /// Includes bearing (heading) information if available from the device.
  Stream<Position> getPositionStream({
    LocationAccuracy desiredAccuracy =
        LocationAccuracy.best, // High accuracy for navigation
    int distanceFilter = 1, // Notify about changes of at least 1 meter
  }) async* {
    if (!_isPermissionGranted) {
      // If permissions are not granted, we cannot start the stream.
      // This is a simple check; in a real app, you might want to handle
      // this more gracefully, perhaps by throwing an exception or
      // returning a stream that emits an error.
      throw LocationPermissionDeniedException();
    }

    // Asynchronously check permissions and service status before returning the stream
    // This part is tricky as the stream needs to be returned synchronously.
    // A common pattern is to return null or throw if permissions aren't granted
    // and let the caller handle it. Or, handle permission requests outside
    // before calling this. For simplicity here, we assume permissions are handled.

    // A better approach for production would be to have a method that
    // ensures permissions and then starts the stream, or the stream itself
    // could emit error events if permissions are denied during its operation.

    final LocationSettings locationSettings = LocationSettings(
      accuracy: desiredAccuracy,
      distanceFilter: distanceFilter,
    );

    Stream<Position> positionStream = Geolocator.getPositionStream(
      locationSettings: locationSettings,
    );

    await for (final position in positionStream) {
      yield position;
    }
  }
}

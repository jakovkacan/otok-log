import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:permission_handler/permission_handler.dart';

part 'location_permission_event.dart';

part 'location_permission_state.dart';

class LocationPermissionBloc
    extends Bloc<LocationPermissionEvent, LocationPermissionState> {
  LocationPermissionBloc() : super(LocationPermissionInitial()) {
    on<CheckLocationPermission>(_onCheckLocationPermission);
    on<RequestLocationPermission>(_onRequestLocationPermission);
    on<OpenAppSettings>(_onOpenAppSettings);
  }

  Future<void> _onCheckLocationPermission(
    CheckLocationPermission event,
    Emitter<LocationPermissionState> emit,
  ) async {
    emit(LocationPermissionLoading());
    // First, check if location services are enabled on the device
    bool isLocationServiceEnabled =
        await Permission.locationWhenInUse.serviceStatus.isEnabled;
    if (!isLocationServiceEnabled) {
      emit(LocationServicesDisabled());
      return;
    }

    final status = await Permission.locationWhenInUse.status;
    _emitPermissionStatus(status, emit);
  }

  Future<void> _onRequestLocationPermission(
    RequestLocationPermission event,
    Emitter<LocationPermissionState> emit,
  ) async {
    emit(LocationPermissionLoading());
    // First, check if location services are enabled on the device
    bool isLocationServiceEnabled =
        await Permission.locationWhenInUse.serviceStatus.isEnabled;
    if (!isLocationServiceEnabled) {
      emit(LocationServicesDisabled());
      // Optionally, you could try to request service enablement here if desired,
      // though permission_handler itself doesn't directly do this.
      // You might use another plugin or platform channels.
      // For now, we just indicate it's disabled.
      return;
    }

    final status = await Permission.locationWhenInUse.request();
    _emitPermissionStatus(status, emit);
  }

  Future<void> _onOpenAppSettings(
    OpenAppSettings event,
    Emitter<LocationPermissionState> emit,
  ) async {
    // This doesn't change the BLoC state directly,
    // but triggers an action. The UI might re-check permission after returning from settings.
    await openAppSettings();
  }

  void _emitPermissionStatus(
    PermissionStatus status,
    Emitter<LocationPermissionState> emit,
  ) {
    if (status.isGranted) {
      emit(LocationPermissionGranted());
    } else if (status.isDenied) {
      emit(LocationPermissionDenied());
    } else if (status.isPermanentlyDenied) {
      emit(LocationPermissionPermanentlyDenied());
    } else if (status.isRestricted) {
      emit(LocationPermissionRestricted());
    } else {
      // Handle other potential statuses or default to initial/denied
      emit(LocationPermissionInitial()); // Or LocationPermissionDenied()
    }
  }
}

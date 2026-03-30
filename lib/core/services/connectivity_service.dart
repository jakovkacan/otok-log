import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

/// A service that monitors the network connectivity status.
class ConnectivityService {
  final Connectivity _connectivity = Connectivity();

  // A stream that emits the current connectivity status.
  late final Stream<ConnectivityResult> connectionStream;

  // A ValueNotifier that holds the latest connectivity status.
  // This is useful for widgets that need to rebuild on change.
  final ValueNotifier<ConnectivityResult> connectionStatusNotifier =
  ValueNotifier(ConnectivityResult.none);

  ConnectivityService() {
    // Listen to connectivity changes and update the notifier.
    // The onConnectivityChanged stream now emits a List<ConnectivityResult>.
    // We take the first result from the list.
    connectionStream =
        _connectivity.onConnectivityChanged.map((results) => results.first);
    connectionStream.listen((ConnectivityResult result) {
      connectionStatusNotifier.value = result;
    });
  }

  /// Checks the initial connectivity status upon app startup.
  Future<void> checkInitialConnection() async {
    // checkConnectivity also returns a List now.
    final results = await _connectivity.checkConnectivity();
    connectionStatusNotifier.value = results.first;
  }

  /// Determines if the device is currently connected to the internet.
  bool get isConnected =>
      connectionStatusNotifier.value != ConnectivityResult.none;
}
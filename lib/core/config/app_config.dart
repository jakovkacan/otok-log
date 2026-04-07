import 'package:flutter/material.dart';

class AppConfig {
  AppConfig._();

  static const String mapboxAccessToken = String.fromEnvironment(
    'ACCESS_TOKEN',
  );
  static const List<String> mapboxStyleUrls = [
    "mapbox://styles/goricinaproductions/cmnhsmuzz007u01sf9gbw27aj", // Default style
    // "mapbox://styles/goricinaproductions/cmim65rq0005w01sbe1sffo7w", // Satellite style
    // "mapbox://styles/goricinaproductions/cmim64agv00rm01qt70f04lbu", // Light style
    // "mapbox://styles/goricinaproductions/cmim5vlj500jk01r07joc231i", // Dark style
  ];

  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
}

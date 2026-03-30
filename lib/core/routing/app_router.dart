import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/widgets/no_internet_screen.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class AppRoutePaths {
  static const String profile = '/profile';
  static const String editProfile = '$profile$edit';
  static const String edit = '/edit';
  static const String login = '/login';
  static const String register = '/register';
  static const String finishRegister = '/finish-register';
  static const String settings = '/settings';
  static const String aboutApp = '$settings/about';
}

GoRouter createRouter() {
  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: AppRoutePaths.login,
    routes: [
      GoRoute(
        path: AppRoutePaths.login,
        builder: (context, state) => const NoInternetScreen(),
      ),
    ],
  );
}

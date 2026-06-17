import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/routing/page_transitions.dart';
import 'package:otoklog/core/shell/main_app_shell.dart';
import 'package:otoklog/core/widgets/error_screen.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/presentation/screens/finish_register_screen.dart';
import 'package:otoklog/features/auth/domain/entities/user.dart';
import 'package:otoklog/features/friends/presentation/screens/friend_detail_screen.dart';
import 'package:otoklog/features/friends/presentation/screens/friends_screen.dart';
import 'package:otoklog/features/auth/presentation/screens/login_screen.dart';
import 'package:otoklog/features/auth/presentation/screens/register_screen.dart';
import 'package:otoklog/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:otoklog/features/explore/presentation/screens/explore_screen.dart';
import 'package:otoklog/features/map/domain/entities/island_summary.dart';
import 'package:otoklog/features/map/presentation/bloc/map_bloc.dart';
import 'package:otoklog/features/map/presentation/screens/map_screen.dart';
import 'package:otoklog/features/map/presentation/widgets/island_expandable_sheet.dart';
import 'package:otoklog/features/passport/presentation/screens/passport_screen.dart';
import 'package:otoklog/features/settings/presentation/screens/settings_screen.dart';
import 'package:otoklog/features/trips/domain/entities/trip.dart';
import 'package:otoklog/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:otoklog/features/trips/presentation/screens/trip_detail_screen.dart';
import 'package:otoklog/features/trips/presentation/screens/trips_screen.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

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
  static const String map = '/map';
  static const String islandPreview = '$map/island-preview';
  static const String explore = '/explore';
  static const String exploreIslandPreview = '$explore/island-preview';
  static const String trips = '/trips';
  static const String tripDetail = '$trips/detail';
  static const String friends = '/friends';
  static const String friendDetail = '$friends/detail';
  static const String passport = '/passport';
  static const String search = '/passport';
}

GoRouter createRouter(AuthBloc authBloc) {
  final authNotifier = AuthNotifier(authBloc);

  return GoRouter(
    navigatorKey: navigatorKey,
    initialLocation: AppRoutePaths.register,
    refreshListenable: authNotifier,
    routes: [
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return MainAppShell(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          /// Branch 1: Trips
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.trips,
                name: 'trips',
                builder: (BuildContext context, GoRouterState state) =>
                    const TripsScreen(),
                routes: [
                  GoRoute(
                    path: 'detail',
                    parentNavigatorKey: navigatorKey,
                    pageBuilder: (BuildContext context, GoRouterState state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      final trip = extra?['trip'] as Trip?;
                      final tripsBloc = extra?['tripsBloc'] as TripsBloc?;

                      if (trip == null || tripsBloc == null) {
                        return const MaterialPage(child: SizedBox.shrink());
                      }

                      return MaterialPage(
                        child: BlocProvider.value(
                          value: tripsBloc,
                          child: TripDetailScreen(initialTrip: trip),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          /// Branch 2: Explore
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.explore,
                name: 'explore',
                builder: (BuildContext context, GoRouterState state) =>
                    const ExploreScreen(),
                routes: [
                  GoRoute(
                    path: 'island-preview',
                    parentNavigatorKey: navigatorKey,
                    pageBuilder: (BuildContext context, GoRouterState state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      final island = extra?['island'] as IslandSummary?;
                      final exploreBloc = extra?['exploreBloc'] as ExploreBloc?;

                      if (island == null || exploreBloc == null) {
                        return const MaterialPage(child: SizedBox.shrink());
                      }

                      return ModalSheetPage(
                        swipeDismissible: true,
                        barrierColor: Colors.transparent,
                        barrierDismissible: true,
                        child: IslandExpandableSheet(
                          island: island,
                          onDismissed: () {},
                          onVisitedToggle: (wasVisited) {
                            exploreBloc.add(
                              ExploreVisitedToggled(
                                islandId: island.id,
                                isVisited: wasVisited,
                              ),
                            );
                          },
                          onWishlistToggle: (wasWishlisted) {
                            exploreBloc.add(
                              ExploreWishlistedToggled(
                                islandId: island.id,
                                isWishlisted: wasWishlisted,
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          /// Branch 3: Map
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.map,
                name: 'map',
                builder: (BuildContext context, GoRouterState state) =>
                    const MapScreen(),
                routes: [
                  GoRoute(
                    path: 'island-preview',
                    // Use root navigator so the sheet overlays the whole screen,
                    // including the bottom navigation bar.
                    parentNavigatorKey: navigatorKey,
                    pageBuilder: (BuildContext context, GoRouterState state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      final island = extra?['island'] as IslandSummary?;
                      final mapBloc = extra?['mapBloc'] as MapBloc?;

                      if (island == null || mapBloc == null) {
                        return const MaterialPage(child: SizedBox.shrink());
                      }

                      return ModalSheetPage(
                        swipeDismissible: true,
                        barrierColor: Colors.transparent,
                        barrierDismissible: true,
                        child: IslandExpandableSheet(
                          island: island,
                          onDismissed: () =>
                              mapBloc.add(const IslandPreviewDismissed()),
                          onVisitedToggle: (_) =>
                              mapBloc.add(IslandVisitedToggled(island.id)),
                          onWishlistToggle: (_) =>
                              mapBloc.add(IslandWishlistToggled(island.id)),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),

          /// Branch 4: Passport
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.passport,
                name: 'passport',
                builder: (BuildContext context, GoRouterState state) =>
                    const PassportScreen(),
              ),
            ],
          ),

          /// Branch 5: Friends
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutePaths.friends,
                name: 'friends',
                builder: (BuildContext context, GoRouterState state) =>
                    const FriendsScreen(),
                routes: [
                  GoRoute(
                    path: 'detail',
                    parentNavigatorKey: navigatorKey,
                    pageBuilder: (BuildContext context, GoRouterState state) {
                      final extra = state.extra as Map<String, dynamic>?;
                      final user = extra?['user'] as User?;
                      if (user == null) {
                        return const MaterialPage(child: SizedBox.shrink());
                      }
                      return MaterialPage(
                        child: FriendDetailScreen(user: user),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutePaths.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.register,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.finishRegister,
        builder: (context, state) => const FinishRegisterScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
    redirect: (BuildContext context, GoRouterState state) {
      final authState = authBloc.state;
      final isAuthenticated = authState is AuthAuthenticated;
      final isRegistering = authState is AuthRegistrationIncomplete;

      final location = state.matchedLocation;

      final isGoingToLogin = location == AppRoutePaths.login;
      final isGoingToRegister = location == AppRoutePaths.register;
      final isGoingToFinishRegister = location == AppRoutePaths.finishRegister;

      // RULE 1: If user is logged in but registration is not complete,
      // force them to the finish-register screen.
      if (isRegistering && !isGoingToFinishRegister) {
        return AppRoutePaths.finishRegister;
      }

      // RULE 2: If user is fully authenticated...
      if (isAuthenticated) {
        // ...and tries to go to any auth page, redirect to home.
        if (isGoingToLogin || isGoingToRegister || isGoingToFinishRegister) {
          return AppRoutePaths.map;
        }
      }
      // RULE 3: If user is not authenticated at all...
      else if (!isRegistering) {
        // ...and is not trying to access an auth page, redirect to login.
        if (!isGoingToLogin && !isGoingToRegister && !isGoingToFinishRegister) {
          return AppRoutePaths.login;
        }
      }

      // In all other cases, no redirect is needed.
      return null;
    },
    errorBuilder: (context, state) =>
        ErrorScreen(message: state.error.toString()),
  );
}

class AuthNotifier extends ChangeNotifier {
  final AuthBloc authBloc;
  late final StreamSubscription<AuthState> _authSubscription;
  AuthState? _previousState;

  AuthNotifier(this.authBloc) {
    _previousState = authBloc.state;
    _authSubscription = authBloc.stream.listen((state) {
      if (_isRoutingChange(_previousState, state)) {
        notifyListeners(); // only fires when route category actually changes
      }
      _previousState = state;
    });
  }

  bool _isRoutingChange(AuthState? prev, AuthState next) =>
      _routeCategory(prev) != _routeCategory(next);

  // Map each state to a coarse routing bucket
  String _routeCategory(AuthState? state) {
    if (state is AuthAuthenticated || state is AuthChangesLoading) {
      return 'authenticated';
    }
    if (state is AuthRegistrationIncomplete) return 'incomplete';
    if (state is AuthUnauthenticated) return 'unauthenticated';
    return 'loading'; // AuthInitial, AuthLoading, AuthFailure
  }

  @override
  void dispose() {
    _authSubscription.cancel();
    super.dispose();
  }
}

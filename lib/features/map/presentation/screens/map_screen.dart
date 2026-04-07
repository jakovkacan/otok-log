import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:otoklog/core/enums/map_style.dart';
import 'package:otoklog/core/error/error_message_localization.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/core/location/permission/location_permission_bloc.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/utils/show_toast.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/map/presentation/bloc/map_bloc.dart';
import 'package:otoklog/features/settings/bloc/settings_bloc.dart' as s;
import 'package:otoklog/features/settings/data/repositories/settings_repository.dart';
import 'package:otoklog/injection_container.dart' as di;

class MapScreen extends StatelessWidget {
  const MapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        // BlocProvider<MapBloc>(
        //   create: (context) => di.sl<MapBloc>()..add(MapLoadInitialized()),
        // ),
        BlocProvider(
          create: (context) =>
              di.sl<LocationPermissionBloc>()..add(CheckLocationPermission()),
        ),
      ],
      // The child is now a new widget that will have access to the providers.
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final user = context.read<AuthBloc>().state is AuthAuthenticated
        ? (context.read<AuthBloc>().state as AuthAuthenticated).user
        : null;
    final image = user?.avatarUrl;
    final name = user?.displayName;

    return Stack(
      children: [
        BlocBuilder<MapBloc, MapState>(
          builder: (context, state) {
            return FScaffold(
              childPad: false,
              header: FHeader(
                title: Text('Map'),
                suffixes: [
                  FAvatar(
                    image: NetworkImage(image ?? ''),
                    fallback: Center(
                      child: Text(user?.displayName?[0].toUpperCase() ?? '?'),
                    ),
                  ),
                ],
              ),
              child: Builder(
                builder: (context) {
                  return _Body();
                },
              ),
            );
          },
        ),
      ],
    );
  }
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return BlocConsumer<MapBloc, MapState>(
      // listenWhen: (previous, current) {
      //   // We only care about listening if a preview is being shown or hidden, or if there's an error.
      //   // return current is MapLocationError ||
      //   //     current is MapMarkerPreviewActive ||
      //   //     current is MapRoutePreviewActive ||
      //   //     current is MapRouteMarkerPreviewActive ||
      //   //     // This is the key: listen when we are coming FROM a preview state.
      //   //     (previous is MapMarkerPreviewActive &&
      //   //         current is! MapMarkerPreviewActive)
      // },
      listener: (stateContext, state) {
        // if (state is MapLocationError) {
        //   showToast(
        //     context,
        //     message: getTranslatedExceptionMessage(
        //       state.messageKey,
        //       localizations,
        //     ),
        //     isError: true,
        //   );
        // }
        //
        // // Check if we're already on the preview route
        // final currentRoute = GoRouter.of(context).state.matchedLocation;
        // final isAlreadyOnPreview = currentRoute == AppRoutePaths.mapPreview;
        //
        // if (state is MapMarkerPreviewActive) {
        //   context.push(
        //     AppRoutePaths.mapPreview,
        //     extra: {
        //       'place': state.selectedMarkerData,
        //       'isRoutePreview': false,
        //       'stateContext': context,
        //     },
        //   );
        // } else if (state is MapRouteMarkerPreviewActive) {
        //   final newExtra = {
        //     'place': state.selectedMarkerData,
        //     'isRoutePreview': true,
        //     'stateContext': context,
        //     'routePreview': state.selectedRouteData,
        //     'placeIndex': state.selectedMarkerIndex,
        //     'totalPlaces': state.connectionMapPoints.length,
        //   };
        //   // ✅ Replace ONLY when already navigating between places on the same route
        //   if (_lastPreviewState is MapRouteMarkerPreviewActive) {
        //     context.replace(AppRoutePaths.mapPreview, extra: newExtra);
        //   } else {
        //     // Coming from route preview — push on top, keeping route sheet in stack
        //     context.push(AppRoutePaths.mapPreview, extra: newExtra);
        //   }
        // } else if (state is MapRoutePreviewActive) {
        //   // If coming BACK from a route-marker preview, just pop — don't push again
        //   if (_lastPreviewState is MapRouteMarkerPreviewActive) {
        //     // context.pop();
        //   } else {
        //     context.push(
        //       AppRoutePaths.mapPreview,
        //       extra: {
        //         'route': state.selectedRouteData,
        //         'stateContext': context,
        //       },
        //     );
        //   }
        // } else if (state is MapLoadSuccess) {
        //   widget.onDismissPreview();
        // }
        //
        // // ✅ Update tracking variable after each handled state
        // _lastPreviewState =
        //     (state is MapMarkerPreviewActive ||
        //         state is MapRoutePreviewActive ||
        //         state is MapRouteMarkerPreviewActive)
        //     ? state
        //     : null;
      },
      builder: (context, state) {
        final bool isLoading = false;
        //     state is MapLoadInProgress || state is MapInitialized;
        // final isRoutePreviewActive = state is MapRoutePreviewActive;
        // final isPlacePreviewActive = state is MapMarkerPreviewActive;

        return Stack(
          children: [
            _MapWidget(context: context, state: state),
            // DEBUG TEXT FIELD
            // Positioned(
            //   bottom: 85, // Adjust position as needed
            //   left: 10,
            //   right: 10,
            //   child: _DebugText(text: debugText),
            // ),
            // if (!isRoutePreviewActive && !isPlacePreviewActive)
            //   Positioned(
            //     top: Platform.isIOS ? 42 : 53,
            //     right: Platform.isIOS ? 0 : 4.5,
            //     child:
            //         BlocConsumer<
            //           LocationPermissionBloc,
            //           LocationPermissionState
            //         >(
            //           listenWhen: (previous, current) =>
            //               previous is! LocationPermissionGranted &&
            //               current is LocationPermissionGranted,
            //           listener: (context, state) {
            //             if (state is LocationPermissionGranted) {
            //               context.read<MapBloc>().add(
            //                 MapFollowUserLocationToggled(),
            //               );
            //             }
            //           },
            //           builder: (context, state) {
            //             return _Toolbar(context: context, state: state);
            //           },
            //         ),
            //   ),
            // Add the animated route preview overlay
            // AnimatedPositioned(
            //   duration: const Duration(milliseconds: 300),
            //   curve: Curves.easeInOut,
            //   top: overlayTopPosition,
            //   left: 0,
            //   right: 0, // Let the clipper handle the right-side shape
            //   child: routeData != null
            //       ? _RoutePreviewOverlay(routeData: routeData)
            //       : Container(),
            // ),
            // : Positioned(
            //     top: 0,
            //     right: 0,
            //     left: 0,
            //     child: _AltitudeChart(altitudes: altitudes),
            //   ),
            if (isLoading) _LoadingWidget(state: state),
          ],
        );
      },
    );
  }
}

class _MapWidget extends StatelessWidget {
  final BuildContext context;
  final MapState state;

  const _MapWidget({required this.context, required this.state});

  Future<void> _onMapCreated(MapboxMap controller) async {
    controller.setCamera(
      CameraOptions(
        center: Point(coordinates: Position(15.165, 44.086)),
        zoom: 11.0,
        pitch: 45.0,
      ),
    );
    controller.setBounds(
      CameraBoundsOptions(
        // maxZoom: 16.0,
        // minZoom: 8.0,
        bounds: CoordinateBounds(
          southwest: Point(
            coordinates: Position(14.909509635896029, 43.97340892760013),
          ),
          northeast: Point(
            coordinates: Position(15.4041993166011, 44.241168462156274),
          ),
          infiniteBounds: false,
        ),
      ),
    );
    controller.compass.updateSettings(
      CompassSettings(fadeWhenFacingNorth: false),
    );
    controller.scaleBar.updateSettings(ScaleBarSettings(isMetricUnits: true));
    // context.read<MapBloc>().add(MapCreated(controller: controller));
  }

  @override
  Widget build(BuildContext context) {
    final mapStyle = di.sl<SettingsRepository>().mapStyle;

    return MapWidget(
      styleUri: getMapStyleUrl(mapStyle),
      onMapCreated: _onMapCreated,
      onTapListener: (_) {},
      onMapIdleListener: (_) {},
    );
  }
}

class _LoadingWidget extends StatelessWidget {
  final MapState state;

  const _LoadingWidget({required this.state});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Container(
      color: Colors.black.withAlpha(128), // Semi-transparent background
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: 16),
            Text(
              localizations.loading,
              // state is MapLoadInProgress
              //     ? localizations.loading
              //     : localizations.fetchingData,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

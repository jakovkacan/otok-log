import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/localization/locale_manager.dart';
import 'package:otoklog/core/location/permission/location_permission_bloc.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/services/connectivity_service.dart';
import 'package:otoklog/core/services/geojson/geojson_config_service.dart';
import 'package:otoklog/core/services/geojson/geojson_island_index.dart';
import 'package:otoklog/core/services/geojson/geojson_repository.dart';
import 'package:otoklog/core/services/location_service.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/data/repositories/firebase_auth_repository_impl.dart';
import 'package:otoklog/features/auth/domain/repositories/auth_repository.dart';
import 'package:otoklog/features/explore/presentation/bloc/explore_bloc.dart';
import 'package:otoklog/features/map/data/repositories/firebase_island_photo_repository_impl.dart';
import 'package:otoklog/features/map/data/repositories/firebase_island_repository_impl.dart';
import 'package:otoklog/features/map/domain/repositories/island_photo_repository.dart';
import 'package:otoklog/features/map/domain/repositories/island_repository.dart';
import 'package:otoklog/features/map/presentation/bloc/island_photo_bloc.dart';
import 'package:otoklog/features/map/presentation/bloc/map_bloc.dart';
import 'package:otoklog/features/settings/bloc/settings_bloc.dart';
import 'package:otoklog/features/settings/data/repositories/settings_repository.dart';
import 'package:otoklog/features/trips/data/repositories/firebase_trip_repository_impl.dart';
import 'package:otoklog/features/trips/domain/repositories/trip_repository.dart';
import 'package:otoklog/features/passport/presentation/bloc/passport_bloc.dart';
import 'package:otoklog/features/trips/presentation/bloc/trips_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

final sl = GetIt.instance;

Future<void> init() async {
  //==================
  // External Dependencies
  //==================
  final sharedPreferences = await SharedPreferences.getInstance();
  sl.registerLazySingleton<SharedPreferences>(() => sharedPreferences);
  sl.registerSingleton<FlutterSecureStorage>(const FlutterSecureStorage());
  sl.registerSingleton<FirebaseAuth>(FirebaseAuth.instance);
  sl.registerSingleton<FirebaseFirestore>(FirebaseFirestore.instance);
  sl.registerSingleton<FirebaseStorage>(FirebaseStorage.instance);
  sl.registerSingleton<FirebaseFunctions>(FirebaseFunctions.instance);
  sl.registerSingleton<FirebaseMessaging>(FirebaseMessaging.instance);

  //==================
  // Core Services
  //==================
  sl.registerLazySingleton<LocaleManager>(() => LocaleManager());

  sl.registerLazySingleton<ConnectivityService>(() => ConnectivityService());
  sl.registerLazySingleton<LocationService>(() => LocationService());
  sl.registerLazySingleton<GeoJsonConfigService>(() => GeoJsonConfigService());

  //==================
  // Repositories
  //==================

  sl.registerLazySingleton<AuthRepository>(
    () => FirebaseAuthRepositoryImpl(
      firebaseAuth: sl(),
      firestore: sl(),
      firebaseStorage: sl(),
      firebaseMessaging: sl(),
    ),
  );

  sl.registerLazySingleton<SettingsRepository>(
    () => SettingsRepository(
      prefs: sl<SharedPreferences>(),
      localeManager: sl<LocaleManager>(),
    ),
  );

  sl.registerLazySingleton<GeoJsonRepository>(() => GeoJsonRepository(sl()));
  sl.registerLazySingleton<GeoJsonIslandIndex>(
    () => GeoJsonIslandIndex(sl<GeoJsonConfigService>()),
  );

  sl.registerLazySingleton<IslandRepository>(
    () => FirebaseIslandRepositoryImpl(firestore: sl()),
  );

  sl.registerLazySingleton<TripRepository>(
    () => FirebaseTripRepositoryImpl(firestore: sl()),
  );

  sl.registerLazySingleton<IslandPhotoRepository>(
    () => FirebaseIslandPhotoRepositoryImpl(firestore: sl(), storage: sl()),
  );

  //==================
  // Features // BLoCs
  //==================

  sl.registerLazySingleton<AuthBloc>(
    () => AuthBloc(authRepository: sl(), secureStorage: sl()),
  );

  sl.registerFactory(() => SettingsBloc(settingsRepository: sl()));

  sl.registerFactory<LocationPermissionBloc>(() => LocationPermissionBloc());
  sl.registerFactory<MapBloc>(
    () => MapBloc(
      authRepository: sl(),
      islandRepository: sl(),
    ),
  );

  sl.registerFactory<ExploreBloc>(
    () => ExploreBloc(
      authRepository: sl(),
      islandRepository: sl(),
    ),
  );

  sl.registerFactory<TripsBloc>(
    () => TripsBloc(
      authRepository: sl(),
      tripRepository: sl(),
    ),
  );

  sl.registerFactory<IslandPhotoBloc>(
    () => IslandPhotoBloc(photoRepository: sl()),
  );

  sl.registerFactory<PassportBloc>(
    () => PassportBloc(
      authRepository: sl(),
      geoJsonIndex: sl(),
    ),
  );

  //==================
  // Routing
  //==================

  sl.registerSingleton<GoRouter>(createRouter(sl<AuthBloc>()));
}

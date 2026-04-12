import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:otoklog/core/config/app_config.dart';
import 'package:otoklog/core/localization/locale_manager.dart';
import 'package:otoklog/core/services/connectivity_service.dart';
import 'package:otoklog/core/services/geojson/geojson_config_service.dart';
import 'package:otoklog/core/widgets/no_internet_screen.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/settings/bloc/settings_bloc.dart';
import 'package:otoklog/features/settings/data/repositories/settings_repository.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/firebase_options.dart';

import 'injection_container.dart' as di;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([.portraitUp, .portraitDown]);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    await di.init();

    await di.sl<ConnectivityService>().checkInitialConnection();

    await di.sl<GeoJsonConfigService>().initialize();

    MapboxOptions.setAccessToken(AppConfig.mapboxAccessToken);

    timeDilation = 1.0;

    runApp(const App());
  } on GeoJsonInitException catch (e) {
    print(e);
  } catch (e, stackTrace) {
    print('Failed to initialize the app error: $e, stackTrace: $stackTrace');
  }
}

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final SettingsRepository _settings;

  @override
  void initState() {
    super.initState();
    _settings = di.sl<SettingsRepository>();
    _settings.addListener(_onSettingsChanged);
  }

  @override
  void dispose() {
    _settings.removeListener(_onSettingsChanged);
    super.dispose();
  }

  void _onSettingsChanged() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = FThemes.blue.light.touch;

    final connectivityService = di.sl<ConnectivityService>();
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: di.sl<SettingsBloc>()),
        BlocProvider.value(value: di.sl<AuthBloc>()),
      ],
      child: MaterialApp.router(
        title: 'OtokLog',
        theme: theme.toApproximateMaterialTheme(),
        routerConfig: di.sl<GoRouter>(),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: LocaleManager.supportedLocales,
        locale: _settings.locale,
        builder: (context, child) {
          return ValueListenableBuilder<ConnectivityResult>(
            valueListenable: connectivityService.connectionStatusNotifier,
            builder: (context, connectionStatus, _) {
              final isConnected = connectionStatus != ConnectivityResult.none;
              return Stack(
                children: [
                  // The main app is always here, but might be invisible.
                  FTheme(
                    data: theme,
                    child: FToaster(child: child!),
                  ),
                  // If not connected, show the overlay.
                  if (!isConnected)
                    const Positioned.fill(child: NoInternetScreen()),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

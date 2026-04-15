import 'package:otoklog/core/config/app_config.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';

enum MapStyle { normal, satellite, dark, light }

String getMapStyleUrl(MapStyle style) {
  switch (style) {
    case MapStyle.normal:
      return AppConfig.mapboxStyleUrls[0];
    case MapStyle.satellite:
      return AppConfig.mapboxStyleUrls[1];
    case MapStyle.light:
      return AppConfig.mapboxStyleUrls[2];
    case MapStyle.dark:
      return AppConfig.mapboxStyleUrls[3];
  }
}

String getMapStyleName(MapStyle style, AppLocalizations localizations) {
  switch (style) {
    case MapStyle.normal:
      return localizations.settingsMapStyleNormal;
    case MapStyle.satellite:
      return localizations.settingsMapStyleSatellite;
    case MapStyle.dark:
      return localizations.settingsMapStyleDark;
    case MapStyle.light:
      return localizations.settingsMapStyleLight;
  }
}

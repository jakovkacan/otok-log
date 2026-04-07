import 'package:otoklog/core/localization/generated/app_localizations.dart';

String getTranslatedExceptionMessage(
  String key,
  AppLocalizations localizations,
) {
  switch (key) {
    case 'errorLocationServicesDisabled':
      return localizations.errorLocationServicesDisabled;
    case 'errorLocationPermissionDenied':
      return localizations.errorLocationPermissionDenied;
    case 'errorLocationPermissionDeniedForever':
      return localizations.errorLocationPermissionDeniedForever;
    default:
      return localizations.errorGeneric; // Fallback
  }
}

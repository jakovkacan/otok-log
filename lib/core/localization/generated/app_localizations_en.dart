// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'OtokLog';

  @override
  String get register => 'Register';

  @override
  String get login => 'Login';

  @override
  String get email => 'Email';

  @override
  String get pleaseEnterAValidEmail => 'Please enter a valid email address.';

  @override
  String get password => 'Password';

  @override
  String get repeatPassword => 'Repeat Password';

  @override
  String get passwordTooShort => 'Password must be at least 6 characters long';

  @override
  String get passwordsDoNotMatch => 'Passwords do not match';

  @override
  String get pleaseEnterAPassword => 'Please enter a password.';

  @override
  String get alreadyHaveAnAccount => 'Already have an account?';

  @override
  String get dontHaveAnAccount => 'Don\'t have an account?';

  @override
  String get finishProfileTitle => 'Finish Your Profile';

  @override
  String get displayNameLabel => 'Display Name';

  @override
  String get pleaseEnterDisplayName => 'Please enter your display name.';

  @override
  String get usernameLabel => 'Username';

  @override
  String get usernameHintNoSpaces => 'No spaces allowed';

  @override
  String get usernameAllowedChars =>
      'Only letters, numbers, and underscores are allowed.';

  @override
  String get pleaseEnterUsername => 'Please enter a username.';

  @override
  String get completeRegistration => 'Complete Registration';

  @override
  String get loading => 'Loading...';

  @override
  String get fetchingData => 'Fetching data...';

  @override
  String get error => 'Error';

  @override
  String get errorGeneric => 'An error occurred. Please try again.';

  @override
  String get errorUnexpected =>
      'An unexpected error occurred. Please try again later.';

  @override
  String get errorNoInternetTitle => 'No Internet Connection';

  @override
  String get errorNoInternetContent =>
      'Please check your internet connection and try again.';

  @override
  String get errorLocationServicesDisabled =>
      'Location services are disabled. Please enable them in settings.';

  @override
  String get errorLocationPermissionDenied => 'Location permission denied.';

  @override
  String get errorLocationPermissionDeniedForever =>
      'Location permission permanently denied. Please enable it in settings.';

  @override
  String get settings => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsMapStyle => 'Map style';

  @override
  String get settingsMapStyleNormal => 'Normal';

  @override
  String get settingsMapStyleSatellite => 'Satellite';

  @override
  String get settingsMapStyleDark => 'Dark';

  @override
  String get settingsMapStyleLight => 'Light';
}

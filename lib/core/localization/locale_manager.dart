import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';

const String _kLocalePreferenceKey = 'app_locale';
const Locale _kDefaultAppLocale = Locale('en');

class LocaleManager with ChangeNotifier {
  Locale _appLocale;

  // Define your supported locales here, matching what's in MaterialApp
  static final List<Locale> supportedLocales = [Locale('en')];

  static String getLocaleName(Locale locale, AppLocalizations localizations) {
    final tag = locale.toLanguageTag();
    return switch (tag) {
      'en' => localizations.settingsLanguageEnglish,
      _ => tag,
    };
  }

  LocaleManager({Locale defaultLocale = const Locale('en')})
    : _appLocale = defaultLocale {
    _loadLocalePreference(); // Load saved preference on initialization
  }

  Locale get appLocale => _appLocale;

  String get currentLanguageCode => _appLocale.languageCode;

  Future<void> setLocale(Locale locale) async {
    if (!supportedLocales.contains(locale)) {
      return;
    }

    if (_appLocale == locale) return;

    _appLocale = locale;
    notifyListeners();

    // Persist the chosen locale
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLocalePreferenceKey,
      locale.toLanguageTag(),
    ); // e.g., "en" or "hr"
  }

  Future<void> _loadLocalePreference() async {
    final prefs = await SharedPreferences.getInstance();
    final String? savedLocaleTag = prefs.getString(_kLocalePreferenceKey);

    if (savedLocaleTag != null) {
      try {
        final savedLocale = _parseLocale(savedLocaleTag);
        if (supportedLocales.contains(savedLocale)) {
          _appLocale = savedLocale;
        } else {
          // Optionally set to a default if the saved one is no longer supported
        }
      } catch (e) {}
    } else {}
    // No need to notifyListeners here as it's part of initialization
    // and MaterialApp will pick it up on first build.
  }

  // Helper to parse locale string, e.g., "en" or "en-US"
  static Locale _parseLocale(String localeTag) {
    final parts = localeTag.split('-');
    if (parts.length > 1) {
      return Locale(parts[0], parts[1]);
    }
    return Locale(parts[0]);
  }

  // Helper to get a supported locale by language code, or a default
  static Locale getSupportedLocaleByLanguageCode(String languageCode) {
    if (supportedLocales.isEmpty) {
      // If the list is truly empty (e.g. misconfiguration or cleared in a test)
      // return the ultimate default.
      return _kDefaultAppLocale;
    }

    // Try to find the requested language code
    for (final loc in supportedLocales) {
      if (loc.languageCode == languageCode) {
        return loc;
      }
    }

    // If not found, try to find 'en'
    for (final loc in supportedLocales) {
      if (loc.languageCode == 'en') {
        return loc;
      }
    }

    // If 'en' is also not found (which means 'en' wasn't in supportedLocales)
    // return the first locale from the (non-empty at this point) supportedLocales list.
    // This part is reached ONLY if supportedLocales is not empty AND 'en' is not in it.
    return supportedLocales.first;
  }
}

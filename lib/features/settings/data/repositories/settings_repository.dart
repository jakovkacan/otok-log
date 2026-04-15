import 'package:flutter/material.dart';
import 'package:otoklog/core/enums/map_style.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:otoklog/core/localization/locale_manager.dart';

const String _kLocaleKey = 'settings_locale';
const String _kMapStyleKey = 'settings_map_style';

class SettingsRepository with ChangeNotifier {
  final SharedPreferences _prefs;
  final LocaleManager _localeManager;

  Locale _locale;
  MapStyle _mapStyle;

  SettingsRepository({
    required SharedPreferences prefs,
    required LocaleManager localeManager,
  }) : _prefs = prefs,
       _localeManager = localeManager,
       _mapStyle = MapStyle
           .values[prefs.getInt(_kMapStyleKey) ?? MapStyle.normal.index],
       _locale = _resolveLocale(prefs);

  Locale get locale => _locale;
  MapStyle get mapStyle => _mapStyle;

  // ─── Locale ───────────────────────────────────────────────────────────────

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return;
    if (!LocaleManager.supportedLocales.contains(locale)) return;

    _locale = locale;
    await _prefs.setString(_kLocaleKey, locale.toLanguageTag());
    await _localeManager.setLocale(locale);
    notifyListeners();
  }

  // ─── Map Style ────────────────────────────────────────────────────────────

  Future<void> setMapStyle(MapStyle style) async {
    if (_mapStyle.index == style.index) return;
    _mapStyle = style;
    await _prefs.setInt(_kMapStyleKey, style.index);
    notifyListeners();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────

  static Locale _resolveLocale(SharedPreferences prefs) {
    final tag = prefs.getString(_kLocaleKey);
    if (tag == null) return const Locale('en');
    final parts = tag.split('-');
    final locale = parts.length > 1
        ? Locale(parts[0], parts[1])
        : Locale(parts[0]);
    return LocaleManager.supportedLocales.contains(locale)
        ? locale
        : const Locale('en');
  }
}

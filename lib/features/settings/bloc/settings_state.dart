part of 'settings_bloc.dart';

sealed class SettingsState extends Equatable {
  const SettingsState();
  @override
  List<Object?> get props => [];
}

final class SettingsInitial extends SettingsState {
  const SettingsInitial();
}

final class SettingsData extends SettingsState {
  final Locale locale;
  final MapStyle mapStyle;

  const SettingsData({required this.locale, required this.mapStyle});

  SettingsData copyWith({Locale? locale, MapStyle? mapStyle}) => SettingsData(
    locale: locale ?? this.locale,
    mapStyle: mapStyle ?? this.mapStyle,
  );

  @override
  List<Object?> get props => [locale, mapStyle];
}

final class SettingsFailure extends SettingsState {
  final String error;
  const SettingsFailure(this.error);
  @override
  List<Object?> get props => [error];
}

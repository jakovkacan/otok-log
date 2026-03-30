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

  const SettingsData({required this.locale});

  SettingsData copyWith({Locale? locale}) =>
      SettingsData(locale: locale ?? this.locale);

  @override
  List<Object?> get props => [locale];
}

final class SettingsFailure extends SettingsState {
  final String error;
  const SettingsFailure(this.error);
  @override
  List<Object?> get props => [error];
}

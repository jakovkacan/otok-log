import 'dart:ui';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:otoklog/core/enums/map_style.dart';
import 'package:otoklog/features/settings/data/repositories/settings_repository.dart';

part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  final SettingsRepository _settingsRepository;

  SettingsBloc({required SettingsRepository settingsRepository})
    : _settingsRepository = settingsRepository,
      super(const SettingsInitial()) {
    on<SettingsLoaded>(_onLoaded);
    on<SettingsLocaleChanged>(_onLocaleChanged);
    on<SettingsMapStyleChanged>(_onMapStyleChanged);
  }

  void _onLoaded(SettingsLoaded event, Emitter<SettingsState> emit) {
    emit(
      SettingsData(
        locale: _settingsRepository.locale,
        mapStyle: _settingsRepository.mapStyle,
      ),
    );
  }

  Future<void> _onLocaleChanged(
    SettingsLocaleChanged event,
    Emitter<SettingsState> emit,
  ) async {
    final current = state;
    if (current is! SettingsData) return;
    try {
      await _settingsRepository.setLocale(event.locale);
      emit(current.copyWith(locale: event.locale));
    } catch (e) {
      emit(SettingsFailure(e.toString()));
      emit(current);
    }
  }

  Future<void> _onMapStyleChanged(
    SettingsMapStyleChanged event,
    Emitter<SettingsState> emit,
  ) async {
    final current = state;
    if (current is! SettingsData) return;
    try {
      await _settingsRepository.setMapStyle(event.mapStyle);
      emit(current.copyWith(mapStyle: event.mapStyle));
    } catch (e) {
      emit(SettingsFailure(e.toString()));
      emit(current);
    }
  }
}

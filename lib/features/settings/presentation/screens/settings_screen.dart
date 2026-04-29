import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/enums/map_style.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/core/localization/locale_manager.dart';
import 'package:otoklog/core/utils/show_toast.dart';
import 'package:otoklog/features/settings/bloc/settings_bloc.dart';
import 'package:otoklog/injection_container.dart' as di;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => di.sl<SettingsBloc>()..add(const SettingsLoaded()),
      child: const _View(),
    );
  }
}

class _View extends StatelessWidget {
  const _View();

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return BlocConsumer<SettingsBloc, SettingsState>(
      listener: (context, state) {
        if (state is SettingsFailure) {
          showToast(context, message: state.error, isError: true);
        }
      },
      builder: (context, state) {
        return FScaffold(
          header: FHeader.nested(
            title: Text(localizations.settings),
            prefixes: [FHeaderAction.back(onPress: () => context.pop())],
          ),
          child: switch (state) {
            SettingsInitial() => const Center(child: FCircularProgress()),
            SettingsFailure() => const Center(child: FCircularProgress()),
            SettingsData() => _SettingsBody(state: state),
          },
        );
      },
    );
  }
}

class _SettingsBody extends StatelessWidget {
  final SettingsData state;

  const _SettingsBody({required this.state});

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        LocaleSelectorTile(currentLocale: state.locale),
        const SizedBox(height: 12),
        MapStyleSelectorTile(currentStyle: state.mapStyle),
        const SizedBox(height: 24),
      ],
    );
  }
}

// ─── Locale Selector ──────────────────────────────────────────────────────────

class LocaleSelectorTile extends StatelessWidget {
  final Locale currentLocale;

  const LocaleSelectorTile({super.key, required this.currentLocale});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return FSelect<Locale>(
      control: .managed(
        initial: currentLocale,
        onChange: (locale) {
          if (locale != null) {
            context.read<SettingsBloc>().add(SettingsLocaleChanged(locale));
          }
        },
      ),
      label: Text(localizations.settingsLanguage),
      items: Map.fromEntries(
        LocaleManager.supportedLocales.map(
          (locale) => MapEntry(
            LocaleManager.getLocaleName(locale, localizations),
            locale,
          ),
        ),
      ),
      prefixBuilder: (context, style, set) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0),
        child: Icon(FIcons.globe),
      ),
    );
  }
}

// ─── Map Style Selector ──────────────────────────────────────────────────────

class MapStyleSelectorTile extends StatelessWidget {
  final MapStyle currentStyle;

  const MapStyleSelectorTile({super.key, required this.currentStyle});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return FSelect<MapStyle>(
      control: .managed(
        initial: currentStyle,
        onChange: (style) {
          if (style != null) {
            context.read<SettingsBloc>().add(SettingsMapStyleChanged(style));
          }
        },
      ),
      label: Text(localizations.settingsMapStyle),
      items: Map.fromEntries(
        MapStyle.values.map(
          (style) => MapEntry(getMapStyleName(style, localizations), style),
        ),
      ),
      prefixBuilder: (context, style, set) => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16.0),
        child: Icon(FIcons.map),
      ),
    );
  }
}


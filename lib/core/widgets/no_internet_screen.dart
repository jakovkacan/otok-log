import 'package:flutter/material.dart';
import 'package:forui/assets.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';

class NoInternetScreen extends StatelessWidget {
  const NoInternetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              Icon(FIcons.wifiOff, size: 80),
              const SizedBox(height: 24),
              Text(
                localizations.errorNoInternetTitle,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: .center,
              ),
              const SizedBox(height: 8),
              Text(
                localizations.errorNoInternetContent,
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: .center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

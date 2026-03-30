import 'package:flutter/material.dart';
import 'package:forui/assets.dart';
import 'package:forui/widgets/scaffold.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';

class ErrorScreen extends StatelessWidget {
  final String? message;
  const ErrorScreen({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return FScaffold(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: .center,
            children: [
              Icon(FIcons.circleX, size: 80, color: Colors.grey),
              const SizedBox(height: 24),
              Text(
                localizations.error,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: .center,
              ),
              const SizedBox(height: 8),
              Text(
                message != null ? message! : localizations.errorUnexpected,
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

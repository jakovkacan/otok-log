import 'package:flutter/material.dart';
import 'package:forui/forui.dart';

class AuthScaffold extends StatelessWidget {
  final String title;
  final Widget child;

  const AuthScaffold({super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);

    return FScaffold(
      // backgroundColor: AppTheme.themeBlack,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .stretch,
            children: [
              Image.asset('assets/images/logo_horizontal_transparent.png', height: 200),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: .center,
                style: theme.typography.xl.copyWith(
                  // color: Colors.black,
                  fontWeight: .bold,
                ),
              ),
              const SizedBox(height: 32),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

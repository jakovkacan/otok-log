import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/core/utils/show_toast.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/presentation/widgets/auth_scaffold.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _login(bool isLoading) {
    if (isLoading) return;

    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        AuthLoginRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AuthScaffold(
      title: localizations.login,
      child: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthFailure) {
            showToast(context, message: state.message, isError: true);
          }
          // The GoRouter redirect will handle navigation on AuthAuthenticated
        },
        builder: (context, state) {
          // While auth is initializing on app start, show a full-screen
          // loading overlay instead of flashing the login form.
          if (state is AuthInitial) {
            return const SizedBox(
              height: 200,
              child: Center(child: FCircularProgress()),
            );
          }

          final isLoading = state is AuthLoading;

          return Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              children: [
                FTextFormField.email(
                  control: .managed(controller: _emailController),
                  label: Text(localizations.email),
                  validator: (value) {
                    if (value == null ||
                        value.isEmpty ||
                        !value.contains('@')) {
                      return localizations.pleaseEnterAValidEmail;
                    }
                    return null;
                  },
                ),
                FTextFormField.password(
                  control: .managed(controller: _passwordController),
                  label: Text(localizations.password),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return localizations.pleaseEnterAPassword;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () => _login(isLoading),
                  prefix: isLoading ? const FCircularProgress() : null,
                  child: Text(localizations.login),
                ),
                FButton(
                  variant: FButtonVariant.ghost,
                  onPress: () => context.go(AppRoutePaths.register),
                  child: Text(localizations.dontHaveAnAccount),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

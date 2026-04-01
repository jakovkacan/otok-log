import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/core/routing/app_router.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/presentation/widgets/auth_scaffold.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _repeatPasswordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _repeatPasswordController.dispose();
    super.dispose();
  }

  void _register(bool isLoading) {
    if (isLoading) return;

    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        AuthRegisterRequested(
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
      title: localizations.register,
      child: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthFailure) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.message)));
          }
          // The GoRouter redirect will handle navigation on AuthRegistrationInProgress
        },
        builder: (context, state) {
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
                    if (value == null || value.length < 6) {
                      return localizations.passwordTooShort;
                    }
                    return null;
                  },
                ),
                FTextFormField.password(
                  control: .managed(controller: _repeatPasswordController),
                  label: Text(AppLocalizations.of(context)!.repeatPassword),
                  validator: (value) {
                    if (value != _passwordController.text) {
                      return AppLocalizations.of(context)!.passwordsDoNotMatch;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () => _register(isLoading),
                  prefix: isLoading ? const FCircularProgress() : null,
                  child: Text(localizations.register),
                ),
                FButton(
                  variant: FButtonVariant.ghost,
                  onPress: () => context.go(AppRoutePaths.login),
                  child: Text(localizations.alreadyHaveAnAccount),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

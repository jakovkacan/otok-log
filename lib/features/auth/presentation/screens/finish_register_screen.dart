import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:forui/forui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:otoklog/core/utils/show_toast.dart';
import 'package:otoklog/features/auth/bloc/auth_bloc.dart';
import 'package:otoklog/features/auth/presentation/widgets/auth_scaffold.dart';
import 'package:otoklog/core/localization/generated/app_localizations.dart';
import 'package:otoklog/features/settings/bloc/settings_bloc.dart';
import 'package:otoklog/features/settings/data/repositories/settings_repository.dart';
import 'package:otoklog/injection_container.dart' as di;

class FinishRegisterScreen extends StatelessWidget {
  const FinishRegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) =>
          SettingsBloc(settingsRepository: di.sl<SettingsRepository>())
            ..add(const SettingsLoaded()),
      child: const _View(),
    );
  }
}

class _View extends StatefulWidget {
  const _View();

  @override
  State<_View> createState() => _ViewState();
}

class _ViewState extends State<_View> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  File? _profileImage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
    }
  }

  void _completeRegistration(bool isLoading) {
    if (isLoading) return;

    if (_formKey.currentState!.validate()) {
      context.read<AuthBloc>().add(
        AuthRegistrationCompleted(
          displayName: _nameController.text.trim(),
          avatarImage: _profileImage,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AuthScaffold(
      title: localizations.finishProfileTitle,
      child: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthFailure) {
            showToast(context, message: state.message, isError: true);
          }
          // GoRouter redirect will handle navigation on success
        },
        builder: (context, state) {
          final isLoading = state is AuthLoading;
          return Form(
            key: _formKey,
            child: Column(
              spacing: 16,
              children: [
                FTappable(
                  onPress: _pickImage,
                  child: FAvatar(
                    size: 100,
                    image: FileImage(_profileImage ?? File('')),
                    fallback: const Icon(FIcons.camera, size: 40),
                  ),
                ),
                const SizedBox(height: 8),
                FTextFormField(
                  control: .managed(controller: _nameController),
                  label: Text(localizations.displayNameLabel),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return AppLocalizations.of(
                        context,
                      )!.pleaseEnterDisplayName;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () => _completeRegistration(isLoading),
                  prefix: isLoading ? const FCircularProgress() : null,
                  child: Text(localizations.completeRegistration),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../core/app_colors.dart';
import '../../widgets/form_page.dart';
import 'auth_frame.dart';
import 'password_field.dart';

class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({super.key});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final AuthController _auth = Get.find<AuthController>();

  @override
  void dispose() {
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_auth.isLoading.value || !validateForm(_formKey)) return;
    FocusScope.of(context).unfocus();
    await _auth.updatePassword(_password.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              title: 'New password',
              detail: 'Choose one you do not use anywhere else.',
            ),
            AuthCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Labeled(
                      'New password',
                      child: PasswordField(
                        controller: _password,
                        isNew: true,
                        hint: 'At least 8 characters',
                        validator: (value) => (value ?? '').length < 8
                            ? 'Use at least 8 characters'
                            : null,
                      ),
                    ),
                    Labeled(
                      'Repeat the password',
                      child: PasswordField(
                        controller: _confirmPassword,
                        isNew: true,
                        onSubmitted: _submit,
                        validator: (value) => value != _password.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Obx(
                      () => PrimaryButton(
                        label: 'Save password',
                        loading: _auth.isLoading.value,
                        onPressed: _submit,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

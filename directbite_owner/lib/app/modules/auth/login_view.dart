import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../core/app_colors.dart';
import '../../widgets/form_page.dart';
import '../../widgets/segment_tabs.dart';
import 'auth_frame.dart';
import 'password_field.dart';

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailFieldKey = GlobalKey<FormFieldState<String>>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final AuthController _auth = Get.find<AuthController>();
  bool _signUp = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (_auth.isLoading.value || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (_signUp) {
      _auth.signUp(_email.text, _password.text);
    } else {
      _auth.signIn(_email.text, _password.text);
    }
  }

  Future<void> _forgotPassword() async {
    if (!(_emailFieldKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    await _auth.sendPasswordResetEmail(_email.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          children: [
            AuthHeader(
              title: _signUp ? 'List your restaurant' : 'Welcome back',
              detail: _signUp
                  ? 'Create an owner account to get started.'
                  : 'Sign in to run your restaurant on DirectBite.',
            ),
            AuthCard(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SegmentTabs<bool>(
                      options: const {false: 'Sign in', true: 'Create account'},
                      selected: _signUp,
                      onChanged: (value) => setState(() => _signUp = value),
                    ),
                    const SizedBox(height: 22),
                    Labeled(
                      'Email',
                      child: TextFormField(
                        key: _emailFieldKey,
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'you@example.com',
                          prefixIcon: Icon(
                            Icons.mail_outline_rounded,
                            size: 20,
                          ),
                        ),
                        validator: (v) {
                          final value = (v ?? '').trim();
                          if (value.isEmpty ||
                              !value.contains('@') ||
                              !value.contains('.')) {
                            return 'Enter a valid email';
                          }
                          return null;
                        },
                      ),
                    ),
                    Labeled(
                      'Password',
                      child: PasswordField(
                        controller: _password,
                        isNew: _signUp,
                        hint: _signUp ? 'At least 8 characters' : null,
                        onSubmitted: _submit,
                        validator: (v) => (v ?? '').length < (_signUp ? 8 : 6)
                            ? 'Use at least ${_signUp ? 8 : 6} characters'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Obx(
                      () => PrimaryButton(
                        label: _signUp ? 'Create account' : 'Sign in',
                        loading: _auth.isLoading.value,
                        onPressed: _submit,
                      ),
                    ),
                    if (!_signUp) ...[
                      const SizedBox(height: 8),
                      Obx(
                        () => TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 48),
                          ),
                          onPressed: _auth.isLoading.value
                              ? null
                              : _forgotPassword,
                          child: const Text('Forgot password?'),
                        ),
                      ),
                    ],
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

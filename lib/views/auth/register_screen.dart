import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

/// NOTE: built from the login layout because the registration mock-up was not
/// received. Replace the layout when the real design is available.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthViewModel>().clearError();
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok = await context
        .read<AuthViewModel>()
        .register(_email.text, _password.text);
    if (ok && mounted) {
      // The user is now signed in; close this page so AuthGate's home shows.
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AuthViewModel>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleIconButton(
                    icon: Icons.arrow_back,
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const BrandPill(),
                  const SizedBox(width: 44, height: 44),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 28),
                    Text('Create your account', style: AppText.headlineLg),
                    const SizedBox(height: 8),
                    Text('Sign up to track your runs and see your progress.',
                        style: AppText.bodyMuted),
                    const SizedBox(height: 24),
                    Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthTextField(
                            label: 'Email address',
                            controller: _email,
                            icon: Icons.mail_outline,
                            hint: 'runner@example.com',
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            validator: validateEmail,
                          ),
                          const SizedBox(height: 16),
                          AuthTextField(
                            label: 'Password',
                            controller: _password,
                            icon: Icons.lock_outline,
                            hint: 'At least 8 characters',
                            obscureText: _obscure,
                            textInputAction: TextInputAction.next,
                            validator: validateNewPassword,
                            suffix: IconButton(
                              tooltip: _obscure
                                  ? 'Show password'
                                  : 'Hide password',
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
                              icon: Icon(
                                _obscure
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                size: 20,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AuthTextField(
                            label: 'Confirm password',
                            controller: _confirm,
                            icon: Icons.lock_outline,
                            hint: 'Re-enter your password',
                            obscureText: _obscure,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            validator: (v) => v != _password.text
                                ? 'Passwords do not match.'
                                : null,
                          ),
                          AuthErrorText(vm.errorMessage),
                          const SizedBox(height: 20),
                          PillButton(
                            label: 'Create Account',
                            trailingIcon: Icons.arrow_forward,
                            loading: vm.isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            AuthFooterLink(
              prompt: 'Already have an account?',
              action: 'Log In',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

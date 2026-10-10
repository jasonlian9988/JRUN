import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../utils/validators.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _sent = false;
  String _sentTo = '';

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
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final ok =
        await context.read<AuthViewModel>().sendPasswordReset(_email.text);
    if (ok && mounted) {
      setState(() {
        _sent = true;
        _sentTo = _email.text.trim();
      });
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
                  // Keeps the brand pill centred (mock has a help button here).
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
                    Text('Reset your password', style: AppText.headlineLg),
                    const SizedBox(height: 8),
                    Text(
                      "Enter your registered email and we'll send you a reset "
                      'link to get you back on track.',
                      style: AppText.bodyMuted,
                    ),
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
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _submit(),
                            validator: validateEmail,
                          ),
                          AuthErrorText(vm.errorMessage),
                          const SizedBox(height: 16),
                          PillButton(
                            label: 'Send Reset Link',
                            trailingIcon: Icons.arrow_forward,
                            loading: vm.isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                    if (_sent) ...[
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.tint,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.mark_email_read_outlined,
                                size: 22, color: AppColors.secondary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Firebase does not reveal whether the email
                                  // is registered, so the wording is conditional.
                                  Text(
                                    'If an account exists for $_sentTo, a reset '
                                    'link is on its way.',
                                    style: AppText.bodyMd,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Didn't get it? Check your spam folder.",
                                    style: AppText.bodyMuted,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: vm.isLoading ? null : _submit,
                        child: Text('Resend link', style: AppText.link),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            AuthFooterLink(
              prompt: 'Remember your password?',
              action: 'Log In',
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

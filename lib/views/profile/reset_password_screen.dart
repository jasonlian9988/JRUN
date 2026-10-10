import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

/// Reset password for a signed-in user. The email is fixed to the account
/// email (no typing), and Resend is rate-limited with a 30 s countdown.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  static const _cooldownSeconds = 30;

  bool _sent = false;
  int _cooldown = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthViewModel>().clearError();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _send() async {
    if (widget.email.isEmpty || _cooldown > 0) return;
    final ok =
        await context.read<AuthViewModel>().sendPasswordReset(widget.email);
    if (!ok || !mounted) return;

    setState(() {
      _sent = true;
      _cooldown = _cooldownSeconds;
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _cooldown--;
        if (_cooldown <= 0) t.cancel();
      });
    });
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
                    Text('Reset your password', style: AppText.headlineLg),
                    const SizedBox(height: 8),
                    Text(
                      "We'll email a reset link to the address on your account. "
                      'You will stay logged in on this device.',
                      style: AppText.bodyMuted,
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 6),
                      child: Text('ACCOUNT EMAIL', style: AppText.labelUnit),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.outlineSoft),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mail_outline,
                              size: 20, color: AppColors.muted),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              widget.email.isEmpty
                                  ? 'No email on this account'
                                  : widget.email,
                              style: AppText.bodyMd,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AuthErrorText(vm.errorMessage),
                    const SizedBox(height: 16),
                    PillButton(
                      label: _sent ? 'Link sent' : 'Send Reset Link',
                      trailingIcon: _sent ? null : Icons.arrow_forward,
                      loading: vm.isLoading,
                      onPressed: (_sent || widget.email.isEmpty) ? null : _send,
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
                                  Text("We've sent a reset link to ${widget.email}.",
                                      style: AppText.bodyMd),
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
                      Center(
                        child: TextButton(
                          onPressed: (_cooldown > 0 || vm.isLoading)
                              ? null
                              : () {
                                  setState(() => _sent = false);
                                  _send();
                                },
                          child: Text(
                            _cooldown > 0
                                ? 'Resend in ${_cooldown}s'
                                : 'Resend link',
                            style: AppText.link.copyWith(
                                color: _cooldown > 0
                                    ? AppColors.muted
                                    : AppColors.primaryDark),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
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

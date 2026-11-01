import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../widgets/auth_widgets.dart';

/// Shown to a signed-in user whose email is not verified yet.
/// The user opens the link in the email, then returns here.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({
    super.key,
    required this.email,
    required this.onVerified,
  });

  final String email;
  final VoidCallback onVerified;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen>
    with WidgetsBindingObserver {
  static const _cooldownSeconds = 30;

  int _cooldown = 0;
  Timer? _timer;
  bool _notVerifiedYet = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthViewModel>().clearError();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  /// When the user comes back from the email app, check automatically.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  Future<void> _check({bool silent = false}) async {
    final ok =
        await context.read<AuthViewModel>().checkVerified(silent: silent);
    if (!mounted) return;
    if (ok) {
      widget.onVerified();
    } else if (!silent) {
      setState(() => _notVerifiedYet = true);
    }
  }

  /// 30 s after a sent email. Longer after a rate-limit error, so that
  /// pressing the button again and again does not keep the block alive.
  static const _rateLimitedCooldownSeconds = 60;

  Future<void> _resend() async {
    if (_cooldown > 0) return;
    final vm = context.read<AuthViewModel>();
    final ok = await vm.resendVerification();
    if (!mounted) return;
    setState(() => _notVerifiedYet = false);
    if (ok) {
      _startCooldown(_cooldownSeconds);
    } else if (vm.rateLimited) {
      _startCooldown(_rateLimitedCooldownSeconds);
    }
  }

  void _startCooldown(int seconds) {
    setState(() => _cooldown = seconds);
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
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: BrandPill(),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 40),
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.tint,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.mark_email_unread_outlined,
                            size: 32, color: AppColors.primaryDark),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('Check your email',
                        textAlign: TextAlign.center,
                        style: AppText.headlineLg),
                    const SizedBox(height: 8),
                    Text(
                        vm.verificationSendFailed
                            ? "We couldn't send a verification link to"
                            : 'We sent a verification link to',
                        textAlign: TextAlign.center,
                        style: AppText.bodyMuted),
                    const SizedBox(height: 2),
                    Text(
                      widget.email,
                      textAlign: TextAlign.center,
                      style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Open the link, then come back here. '
                      "Can't find it? Check your spam folder.",
                      textAlign: TextAlign.center,
                      style: AppText.bodyMuted,
                    ),
                    if (vm.verificationSendFailed && vm.errorMessage == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          'The email could not be sent just now. Wait a '
                          'minute, then tap Resend email.',
                          textAlign: TextAlign.center,
                          style: AppText.bodyMd
                              .copyWith(color: AppColors.error),
                        ),
                      ),
                    if (_notVerifiedYet && vm.errorMessage == null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          "Your email isn't verified yet. Open the link in "
                          'the email, then try again.',
                          textAlign: TextAlign.center,
                          style: AppText.bodyMd
                              .copyWith(color: AppColors.error),
                        ),
                      ),
                    AuthErrorText(vm.errorMessage),
                    const SizedBox(height: 24),
                    PillButton(
                      label: "I've verified my email",
                      trailingIcon: Icons.arrow_forward,
                      loading: vm.isLoading,
                      onPressed: () => _check(),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed:
                            (_cooldown > 0 || vm.isLoading) ? null : _resend,
                        child: Text(
                          _cooldown > 0
                              ? 'Resend email in ${_cooldown}s'
                              : 'Resend email',
                          style: AppText.link.copyWith(
                              color: _cooldown > 0
                                  ? AppColors.muted
                                  : AppColors.primaryDark),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            AuthFooterLink(
              prompt: 'Wrong email address?',
              action: 'Log out',
              onTap: () => context.read<AuthViewModel>().logout(),
            ),
          ],
        ),
      ),
    );
  }
}

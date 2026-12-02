import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_profile.dart';
import '../../repositories/user_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/achievements_viewmodel.dart';
import '../../viewmodels/admin_viewmodel.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_setup_viewmodel.dart';
import '../../viewmodels/profile_store.dart';
import '../../widgets/auth_widgets.dart';
import '../shell/main_shell.dart';
import 'profile_setup_screen.dart';

/// Decides what a signed-in user sees: profile setup (no users/{uid} yet)
/// or the main shell. Created with a ValueKey(uid) so state resets per user.
class ProfileGate extends StatefulWidget {
  const ProfileGate({super.key, required this.uid});

  final String uid;

  @override
  State<ProfileGate> createState() => _ProfileGateState();
}

class _ProfileGateState extends State<ProfileGate> {
  late Future<UserProfile?> _future;
  UserProfile? _justSaved;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = context.read<UserRepository>().getProfile(widget.uid);
  }

  Widget _shell(UserProfile profile) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ProfileStore>(
          create: (_) => ProfileStore(profile),
        ),
        // One admin check per sign-in (this gate is keyed by the uid).
        ChangeNotifierProvider<AdminViewModel>(
          create: (_) => AdminViewModel(uid: widget.uid)..check(),
        ),
        // Achievements and personal bests: one bounded read of the newest
        // runs per sign-in, recomputed when the profile changes.
        ChangeNotifierProvider<AchievementsViewModel>(
          create: (c) =>
              AchievementsViewModel(store: c.read<ProfileStore>())..start(),
        ),
      ],
      child: const MainShell(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = _justSaved;
    if (saved != null) return _shell(saved);

    return FutureBuilder<UserProfile?>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
                child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }
        if (snap.hasError) {
          return _LoadError(
            onRetry: () => setState(_load),
            onLogout: () => context.read<AuthViewModel>().logout(),
          );
        }
        final profile = snap.data;
        if (profile != null) return _shell(profile);

        return ChangeNotifierProvider<ProfileSetupViewModel>(
          create: (c) =>
              ProfileSetupViewModel(c.read<UserRepository>(), widget.uid),
          child: ProfileSetupScreen(
            onSaved: (p) => setState(() => _justSaved = p),
          ),
        );
      },
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry, required this.onLogout});

  final VoidCallback onRetry;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.cloud_off_outlined,
                  size: 40, color: AppColors.muted),
              const SizedBox(height: 16),
              Text("Couldn't load your profile",
                  textAlign: TextAlign.center, style: AppText.headlineLg),
              const SizedBox(height: 8),
              Text('Check your internet connection and try again.',
                  textAlign: TextAlign.center, style: AppText.bodyMuted),
              const SizedBox(height: 24),
              PillButton(label: 'Try again', onPressed: onRetry),
              TextButton(
                onPressed: onLogout,
                child: Text('Log out', style: AppText.link),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

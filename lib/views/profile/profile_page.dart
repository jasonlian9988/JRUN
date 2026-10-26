import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/user_profile.dart';
import '../../repositories/user_repository.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/profile_setup_viewmodel.dart';
import '../../viewmodels/profile_store.dart';
import '../history/history_screen.dart';
import 'profile_setup_screen.dart';
import 'reset_password_screen.dart';

/// Profile tab: identity, lifetime totals, runner stats and account actions.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  void _openEdit(BuildContext context, ProfileStore store) {
    final profile = store.profile;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeContext) => ChangeNotifierProvider<ProfileSetupViewModel>(
          create: (c) =>
              ProfileSetupViewModel(c.read<UserRepository>(), profile.uid),
          child: ProfileSetupScreen(
            isEdit: true,
            initial: profile,
            onSaved: (saved) {
              store.update(saved);
              Navigator.of(routeContext).pop();
            },
          ),
        ),
      ),
    );
  }

  void _openReset(BuildContext context, String email) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ResetPasswordScreen(email: email)),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Log out?', style: AppText.headlineSm),
        content: Text('You will need to log in again to use JRun.',
            style: AppText.bodyMuted),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel', style: AppText.link),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Log out',
                style: AppText.link.copyWith(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      context.read<AuthViewModel>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ProfileStore>();
    final profile = store.profile;
    final email = FirebaseAuth.instance.currentUser?.email ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const _TopBar(),
        const SizedBox(height: 8),
        _Header(name: profile.displayName, email: email),
        const SizedBox(height: 20),
        _LifetimeCard(profile: profile),
        const SizedBox(height: 20),
        _RunnerStats(
          profile: profile,
          onEdit: () => _openEdit(context, store),
        ),
        const SizedBox(height: 20),
        _ActionList(
          onHistory: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => HistoryScreen(uid: profile.uid),
            ),
          ),
          onEdit: () => _openEdit(context, store),
          onReset: () => _openReset(context, email),
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout, size: 18, color: AppColors.errorSoft),
            label: Text('Log out',
                style: AppText.bodyMd.copyWith(
                    color: AppColors.errorSoft, fontWeight: FontWeight.w600)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Image.asset('assets/images/logo.png', width: 22, height: 22),
          const SizedBox(width: 8),
          Text('Profile', style: AppText.headlineMd),
        ],
      ),
    );
  }
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  String first(String s) => String.fromCharCode(s.runes.first).toUpperCase();
  if (parts.length == 1) {
    final runes = parts.first.runes.toList();
    return runes.length >= 2
        ? String.fromCharCodes(runes.take(2)).toUpperCase()
        : first(parts.first);
  }
  return first(parts.first) + first(parts.last);
}

String _plain(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

class _Header extends StatelessWidget {
  const _Header({required this.name, required this.email});

  final String name;
  final String email;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 8),
        Container(
          width: 96,
          height: 96,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.surfaceLow,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.avatarBorder, width: 2),
            boxShadow: AppShadows.card,
          ),
          child: Text(
            _initials(name),
            style: AppText.headlineLg
                .copyWith(color: AppColors.primaryDark, fontSize: 28),
          ),
        ),
        const SizedBox(height: 12),
        Text(name,
            textAlign: TextAlign.center,
            style: AppText.headlineMd.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(email, textAlign: TextAlign.center, style: AppText.bodyMuted),
      ],
    );
  }
}

BoxDecoration _cardDecoration({double radius = 24}) => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: AppColors.amberBorder),
      boxShadow: AppShadows.card,
    );

class _LifetimeCard extends StatelessWidget {
  const _LifetimeCard({required this.profile});
  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('LIFETIME ACTIVITY', style: AppText.labelUnit),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _Metric(
                    value: profile.totalDistanceKm.toStringAsFixed(2),
                    unit: 'km',
                    caption: 'Total Distance',
                  ),
                ),
                Container(width: 1, color: AppColors.statDivider),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: _Metric(
                      value: '${profile.runCount}',
                      unit: 'runs',
                      caption: 'Total Runs',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.unit,
    required this.caption,
  });

  final String value;
  final String unit;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.telemetry),
            ),
            const SizedBox(width: 4),
            Text(unit.toUpperCase(), style: AppText.labelUnit),
          ],
        ),
        const SizedBox(height: 4),
        Text(caption,
            style: AppText.bodySm.copyWith(
                color: AppColors.onSurfaceVariant, fontWeight: FontWeight.w500)),
      ],
    );
  }
}

class _RunnerStats extends StatelessWidget {
  const _RunnerStats({required this.profile, required this.onEdit});

  final UserProfile profile;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Runner Stats', style: AppText.headlineSm),
              TextButton(
                onPressed: onEdit,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 36),
                ),
                child: Text('Edit', style: AppText.link),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                label: 'Age',
                value: profile.age?.toString(),
                unit: 'yrs',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Height',
                value:
                    profile.heightCm == null ? null : _plain(profile.heightCm!),
                unit: 'cm',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StatTile(
                label: 'Weight',
                value:
                    profile.weightKg == null ? null : _plain(profile.weightKg!),
                unit: 'kg',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value, required this.unit});

  final String label;
  final String? value; // null = not provided
  final String unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: _cardDecoration(radius: 20),
      child: Column(
        children: [
          Text(label.toUpperCase(), style: AppText.labelUnit),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(
                child: Text(
                  value ?? '\u2014',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.telemetrySm.copyWith(
                      color: value == null ? AppColors.muted : AppColors.ink),
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 2),
                Text(unit, style: AppText.labelCaption),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionList extends StatelessWidget {
  const _ActionList({
    required this.onHistory,
    required this.onEdit,
    required this.onReset,
  });

  final VoidCallback onHistory;
  final VoidCallback onEdit;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    const divider = Divider(height: 1, thickness: 1, color: AppColors.dividerSoft);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.amberBorder),
        ),
        child: Column(
          children: [
            _ActionRow(icon: Icons.history, label: 'Run history', onTap: onHistory),
            divider,
            _ActionRow(icon: Icons.person_outline, label: 'Edit profile', onTap: onEdit),
            divider,
            _ActionRow(icon: Icons.lock_outline, label: 'Reset password', onTap: onReset),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: AppColors.primaryDark),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label,
                  style: AppText.bodyMd.copyWith(fontWeight: FontWeight.w600)),
            ),
            const Icon(Icons.chevron_right,
                size: 20, color: AppColors.outlineVariant),
          ],
        ),
      ),
    );
  }
}

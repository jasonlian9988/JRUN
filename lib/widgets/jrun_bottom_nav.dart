import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_text.dart';
import 'pressable_scale.dart';

/// Floating bottom navigation capsule from the History / Profile mock-ups.
/// Slots: Home, Events, [Run - elevated centre action], Rank, Profile.
/// Run is an action (opens the tracking screen), not a tab, so [currentIndex]
/// only covers the four real tabs: 0 Home, 1 Events, 2 Rank, 3 Profile.
class JRunBottomNav extends StatelessWidget {
  const JRunBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTab,
    required this.onRun,
  });

  final int currentIndex;
  final ValueChanged<int> onTab;
  final VoidCallback onRun;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 358),
            child: SizedBox(
              height: 84, // 64 capsule + 20 for the lifted Run button
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 64,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xF2FFFFFF),
                        borderRadius: BorderRadius.circular(999),
                        boxShadow: AppShadows.dock,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _NavItem(
                              label: 'Home',
                              icon: Icons.dashboard_outlined,
                              activeIcon: Icons.dashboard,
                              active: currentIndex == 0,
                              onTap: () => onTab(0),
                            ),
                          ),
                          Expanded(
                            child: _NavItem(
                              label: 'Events',
                              icon: Icons.calendar_today_outlined,
                              activeIcon: Icons.calendar_today,
                              active: currentIndex == 1,
                              onTap: () => onTab(1),
                            ),
                          ),
                          const Expanded(child: SizedBox()), // Run slot
                          Expanded(
                            child: _NavItem(
                              label: 'Rank',
                              icon: Icons.leaderboard_outlined,
                              activeIcon: Icons.leaderboard,
                              active: currentIndex == 2,
                              onTap: () => onTab(2),
                            ),
                          ),
                          Expanded(
                            child: _NavItem(
                              label: 'Profile',
                              icon: Icons.person_outline,
                              activeIcon: Icons.person,
                              active: currentIndex == 3,
                              onTap: () => onTab(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.topCenter,
                    child: _RunButton(onTap: onRun),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const StadiumBorder(),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? activeIcon : icon,
            size: 22,
            color: active ? AppColors.primary : AppColors.onSurfaceVariant,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppText.labelCaption.copyWith(
              color: active ? AppColors.ink : AppColors.onSurfaceVariant,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
          // 4px amber dot for the active tab; space is reserved for the others
          // so the icons do not jump when the tab changes.
          const SizedBox(height: 2),
          Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: active ? AppColors.primary : Colors.transparent,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }
}

class _RunButton extends StatelessWidget {
  const _RunButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: 'Run',
          child: PressableScale(
            onTap: onTap,
            builder: (context, tap) => GestureDetector(
              onTap: tap,
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x66DE8A46),
                      offset: Offset(0, 8),
                      blurRadius: 20,
                    ),
                  ],
                ),
                child: const Icon(Icons.play_arrow_rounded,
                    size: 32, color: Colors.white),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Run',
          style: AppText.labelCaption.copyWith(
            color: AppColors.onSurfaceVariant,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

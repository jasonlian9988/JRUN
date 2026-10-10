import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text.dart';
import '../../widgets/auth_widgets.dart';
import '../../widgets/jrun_bottom_nav.dart';
import '../profile/profile_page.dart';

/// Signed-in shell: four tabs plus the centre Run action.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // 0 Home, 1 Events, 2 Rank, 3 Profile

  void _openRun() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _RunPlaceholderScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [
            _PlaceholderTab(
              icon: Icons.dashboard_outlined,
              title: 'Home',
              message: 'Your progress and predictions will appear here.',
            ),
            _PlaceholderTab(
              icon: Icons.calendar_today_outlined,
              title: 'Events',
              message: 'Running events by state will appear here.',
            ),
            _PlaceholderTab(
              icon: Icons.leaderboard_outlined,
              title: 'Rank',
              message: 'The weekly leaderboard will appear here.',
            ),
            ProfilePage(),
          ],
        ),
      ),
      bottomNavigationBar: JRunBottomNav(
        currentIndex: _index,
        onTab: (i) => setState(() => _index = i),
        onRun: _openRun,
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  const _PlaceholderTab({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.tint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AppColors.primaryDark),
            ),
            const SizedBox(height: 16),
            Text(title, style: AppText.headlineLg),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center, style: AppText.bodyMuted),
          ],
        ),
      ),
    );
  }
}

/// Stand-in until the GPS tracking screen exists.
class _RunPlaceholderScreen extends StatelessWidget {
  const _RunPlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: CircleIconButton(
                  icon: Icons.arrow_back,
                  tooltip: 'Back',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            const Expanded(
              child: _PlaceholderTab(
                icon: Icons.play_arrow_rounded,
                title: 'Run tracking',
                message: 'GPS tracking will be built here.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

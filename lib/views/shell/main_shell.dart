import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../repositories/activity_repository.dart';
import '../../services/location_tracking_service.dart';
import '../../viewmodels/profile_store.dart';
import '../../viewmodels/run_viewmodel.dart';
import '../../widgets/jrun_bottom_nav.dart';
import '../events/events_screen.dart';
import '../home/home_tab.dart';
import '../profile/profile_page.dart';
import '../rank/rank_screen.dart';
import '../run/run_screen.dart';

/// Signed-in shell: four tabs plus the centre Run action.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0; // 0 Home, 1 Events, 2 Rank, 3 Profile

  void _openRun() {
    // The run route sits outside the ProfileGate subtree, so the store is
    // passed down explicitly.
    final store = context.read<ProfileStore>();
    final profile = store.profile;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiProvider(
          providers: [
            ChangeNotifierProvider<ProfileStore>.value(value: store),
            ChangeNotifierProvider<RunViewModel>(
              create: (_) => RunViewModel(
                uid: profile.uid,
                displayName: profile.displayName,
                location: LocationTrackingService(),
                activities: ActivityRepository(),
              ),
            ),
          ],
          child: const RunScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: [
            HomeTab(isActive: _index == 0, onStartRun: _openRun),
            const EventsScreen(),
            RankScreen(isActive: _index == 2, onStartRun: _openRun),
            const ProfilePage(),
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

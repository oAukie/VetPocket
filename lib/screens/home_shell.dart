import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/home_widget_service.dart';
import '../services/update_service.dart';
import '../state/app_state.dart';
import '../widgets/update_dialog.dart';
import '../widgets/whats_new_sheet.dart';
import 'food_water_screen.dart';
import 'meds_screen.dart';
import 'pets_screen.dart';
import 'settings_screen.dart';
import 'today_screen.dart';
import 'visits_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _handlePendingShortcut();
      await _maybeShowWhatsNew();
      await _autoCheckForUpdates();
    });
  }

  Future<void> _maybeShowWhatsNew() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    if (!state.shouldShowWhatsNew) return;
    await showWhatsNewSheet(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final appState = context.read<AppState>();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      appState.markAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      appState.checkAutoLockOnResume();
      _handlePendingShortcut();
    }
  }

  Future<void> _handlePendingShortcut() async {
    final shortcut = await HomeWidgetService.consumePendingShortcut();
    if (!mounted || shortcut == null || shortcut.isEmpty) return;
    switch (shortcut) {
      case 'meal':
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const FoodWaterScreen()),
        );
        break;
      case 'widget_meal':
        await showLogFeedingDialog(context);
        break;
      case 'widget_water':
        await showLogWaterDialog(context);
        break;
      case 'widget_dose':
      case 'meds':
        _navigateToTab(shortcut == 'widget_dose' ? 0 : 2);
        break;
      case 'visits':
        _navigateToTab(3);
        break;
      case 'pets':
        _navigateToTab(1);
        break;
    }
  }

  Future<void> _autoCheckForUpdates() async {
    if (!mounted) return;
    final state = context.read<AppState>();
    if (!state.autoCheckUpdates) return;
    final result = await state.checkForUpdates(respectCooldown: true);
    if (!mounted || result == null) return;
    if (result.status == UpdateCheckStatus.updateAvailable &&
        result.update != null) {
      await showUpdateDialog(context, result.update!);
    }
  }

  void _navigateToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final showSettingsBadge = context.select<AppState, bool>(
      (s) => s.availableUpdate != null || s.isBackupOverdue,
    );
    final screens = [
      TodayScreen(onNavigateTab: _navigateToTab),
      const PetsScreen(),
      const MedsScreen(),
      const VisitsScreen(),
      const SettingsScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _navigateToTab,
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: 'Today',
          ),
          const NavigationDestination(
            icon: Icon(Icons.pets_outlined),
            selectedIcon: Icon(Icons.pets_rounded),
            label: 'Pets',
          ),
          const NavigationDestination(
            icon: Icon(Icons.medication_outlined),
            selectedIcon: Icon(Icons.medication_rounded),
            label: 'Meds',
          ),
          const NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            selectedIcon: Icon(Icons.event_note_rounded),
            label: 'Visits',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: showSettingsBadge,
              child: const Icon(Icons.settings_outlined),
            ),
            selectedIcon: Badge(
              isLabelVisible: showSettingsBadge,
              child: const Icon(Icons.settings_rounded),
            ),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

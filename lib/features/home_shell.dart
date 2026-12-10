import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/brand.dart';
import '../widgets/motion.dart';
import '../core/l10n.dart';
import '../services/prayer_engine.dart';
import '../state/app_state.dart';
import 'log/log_screen.dart';
import 'prayer/prayer_arrival_dialog.dart';
import 'settings/blocked_apps_screen.dart';
import 'settings/settings_screen.dart';
import 'today/today_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _dialogScheduled = false;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();

    final PrayerMoment? pending = app.pendingPrayer;
    if (pending != null && !_dialogScheduled) {
      _dialogScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        app.takePendingPrayer();
        _dialogScheduled = false;
        if (!mounted) return;
        await showPrayerArrivalDialog(context, moment: pending);
      });
    }

    return Scaffold(
      backgroundColor: Brand.background,
      body: GlowBackdrop(
        // الحافة العلوية بتتحجز هنا مرة واحدة لكل التابات: الشريط بيغطي
        // أول سطر لو التاب بدأ من y=0 (زي شاشة التطبيقات).
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _index,
            children: <Widget>[
              TodayScreen(onOpenApps: () => setState(() => _index = 1)),
              const BlockedAppsScreen(embedded: true),
              const LogScreen(),
              const SettingsScreen(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Brand.surface.withValues(alpha: 0.92),
          border: const Border(top: BorderSide(color: Brand.border)),
          boxShadow: Brand.glowShadow(blur: 30, opacity: 0.22),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (int index) => setState(() => _index = index),
          destinations: <Widget>[
            NavigationDestination(
              icon: const Icon(Icons.home_outlined),
              selectedIcon: const Icon(Icons.home_rounded),
              label: s.navToday,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: s.navApps,
            ),
            NavigationDestination(
              icon: const Icon(Icons.bar_chart_outlined),
              selectedIcon: const Icon(Icons.bar_chart_rounded),
              label: s.navStats,
            ),
            NavigationDestination(
              icon: const Icon(Icons.tune_outlined),
              selectedIcon: const Icon(Icons.tune),
              label: s.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}

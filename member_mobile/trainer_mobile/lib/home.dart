import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'glass.dart';
import 'gym.dart';
import 'motion.dart';
import 'plan.dart';
import 'progress.dart';
import 'today.dart';
import 'widgets.dart';

/// Signed-in shell with a frosted bottom tab bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  // Only the tab on show loads at launch; the others load the first time they are opened.
  final Set<int> _visited = {0};

  static const _tabs = <Widget>[TodayScreen(), PlanScreen(), ProgressScreen(), GymScreen(), AccountScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      // A tab is built on its first visit and then stays mounted (so it keeps
      // its data and scroll position); only the active one is visible, and
      // the change cross-fades.
      body: SafeArea(
        bottom: false,
        child: Stack(fit: StackFit.expand, children: [
          for (var i = 0; i < _tabs.length; i++) _TabPane(key: ValueKey(i), active: i == _index, child: _visited.contains(i) ? _tabs[i] : const SizedBox.shrink()),
        ]),
      ),
      bottomNavigationBar: GlassBar(
        child: NavigationBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          indicatorColor: FQ.gold.withValues(alpha: 0.3),
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          selectedIndex: _index,
          animationDuration: motionDuration(context, const Duration(milliseconds: 420)),
          onDestinationSelected: (i) {
            if (i == _index) return;
            HapticFeedback.selectionClick();
            setState(() {
              _index = i;
              _visited.add(i);
            });
          },
          destinations: const [
            NavigationDestination(icon: Icon(Icons.today_outlined), selectedIcon: Icon(Icons.today), label: 'Today'),
            NavigationDestination(icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Plan'),
            NavigationDestination(icon: Icon(Icons.insights_outlined), selectedIcon: Icon(Icons.insights), label: 'Progress'),
            NavigationDestination(icon: Icon(Icons.storefront_outlined), selectedIcon: Icon(Icons.storefront), label: 'Gym'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Me'),
          ],
        ),
      ),
    );
  }
}

/// One tab's content. Hidden tabs ignore touches, focus and screen readers and
/// pause their animations, so entrances play the first time a tab is opened.
class _TabPane extends StatelessWidget {
  const _TabPane({super.key, required this.active, required this.child});
  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = motionDuration(context, const Duration(milliseconds: 220));
    return IgnorePointer(
      ignoring: !active,
      child: ExcludeSemantics(
        excluding: !active,
        child: ExcludeFocus(
          excluding: !active,
          child: AnimatedOpacity(
            opacity: active ? 1 : 0,
            duration: duration,
            curve: Curves.easeOut,
            child: AnimatedSlide(
              offset: active ? Offset.zero : const Offset(0, 0.015),
              duration: duration,
              curve: Curves.easeOutCubic,
              child: TickerMode(enabled: active, child: TabActive(active: active, child: child)),
            ),
          ),
        ),
      ),
    );
  }
}

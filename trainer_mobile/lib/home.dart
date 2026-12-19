import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'account.dart';
import 'clients.dart';
import 'glass.dart';
import 'library.dart';
import 'motion.dart';
import 'today.dart';

/// Signed-in shell with a frosted bottom tab bar.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  // Only tabs that have been opened are built, so launch makes one screen's calls, not four.
  final Set<int> _visited = {0};
  static const _tabs = <Widget>[TodayScreen(), ClientsScreen(), LibraryScreen(), AccountScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: SafeArea(bottom: false, child: FadeIndexedStack(index: _index, children: [for (var i = 0; i < _tabs.length; i++) _visited.contains(i) ? _tabs[i] : const SizedBox.shrink()])),
      bottomNavigationBar: GlassBar(
        child: Stack(children: [
          NavigationBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            indicatorColor: FQ.gold.withValues(alpha: 0.3),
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
              NavigationDestination(icon: Icon(Icons.checklist_outlined), selectedIcon: Icon(Icons.checklist), label: 'Today'),
              NavigationDestination(icon: Icon(Icons.groups_outlined), selectedIcon: Icon(Icons.groups), label: 'Clients'),
              NavigationDestination(icon: Icon(Icons.library_books_outlined), selectedIcon: Icon(Icons.library_books), label: 'Library'),
              NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Me'),
            ],
          ),
          // A gold marker that slides along the top edge to the selected tab.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedAlign(
                  alignment: AlignmentDirectional(-1 + _index * 2 / (_tabs.length - 1), 0),
                  duration: motionDuration(context, const Duration(milliseconds: 260)),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 1 / _tabs.length,
                    child: Center(
                      child: Container(
                        width: 28,
                        height: 3,
                        decoration: BoxDecoration(
                          color: FQ.gold,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(3)),
                          boxShadow: [BoxShadow(color: FQ.gold.withValues(alpha: 0.6), blurRadius: 8)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

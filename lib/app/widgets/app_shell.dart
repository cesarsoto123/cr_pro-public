import 'package:flutter/material.dart';

import '../design/app_breakpoints.dart';
import 'app_bottom_nav.dart';
import 'app_nav_rail.dart';
import 'app_top_bar.dart';

/// Responsive chrome for the personal root pages.
///
/// Compact keeps the existing bottom navigation; medium uses [AppTopBar] and
/// expanded uses [AppNavRail]. Detail routes stay outside this shell.
class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.child,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.onTrain,
    this.hasActiveSession = false,
    this.floatingActionButton,
  });

  final Widget child;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final VoidCallback onTrain;
  final bool hasActiveSession;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;

    if (AppBreakpoints.isCompact(width)) {
      return Scaffold(
        body: SafeArea(bottom: false, child: child),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: AppBottomNav(
          selectedIndex: selectedIndex,
          hasActiveSession: hasActiveSession,
          onDestinationSelected: onDestinationSelected,
          onTrain: onTrain,
        ),
      );
    }

    if (AppBreakpoints.isMedium(width)) {
      return Scaffold(
        appBar: AppTopBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          onTrain: onTrain,
          hasActiveSession: hasActiveSession,
        ),
        floatingActionButton: floatingActionButton,
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              key: const Key('app_shell_content'),
              constraints: const BoxConstraints(maxWidth: 760),
              child: child,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: floatingActionButton,
      body: Row(
        children: [
          AppNavRail(
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            onTrain: onTrain,
            hasActiveSession: hasActiveSession,
          ),
          Expanded(
            child: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  key: const Key('app_shell_content'),
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

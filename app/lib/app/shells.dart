import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../design/widgets/back_guards.dart';
import '../design/widgets/rs_nav_dock.dart';
import 'settings.dart';

/// Each role gets its own four tabs, never a shared menu with items hidden.
List<RsDestination> destinationsFor(BuildContext context, Role role) {
  final l = context.l10n;
  // Outline when idle, filled when you're there.
  const tab = RsDestination.new;
  return switch (role) {
    Role.owner => [
      tab(Icons.home_outlined, Icons.home_rounded, l.tabHome),
      tab(Icons.apartment_outlined, Icons.apartment_rounded, l.tabUnits),
      tab(Icons.payments_outlined, Icons.payments_rounded, l.tabMoney),
      tab(Icons.menu, Icons.menu, l.tabMore),
    ],
    Role.staff => [
      tab(Icons.today_outlined, Icons.today_rounded, l.tabToday),
      tab(Icons.build_outlined, Icons.build_rounded, l.tabIssues),
      tab(Icons.edit_note, Icons.edit_note, l.tabRecord),
      tab(Icons.menu, Icons.menu, l.tabMore),
    ],
    Role.tenant => [
      tab(Icons.home_outlined, Icons.home_rounded, l.tabHome),
      tab(Icons.receipt_long_outlined, Icons.receipt_long_rounded, l.tabBills),
      tab(Icons.build_outlined, Icons.build_rounded, l.tabIssues),
      tab(Icons.menu, Icons.menu, l.tabMore),
    ],
  };
}

class RoleShell extends StatelessWidget {
  const RoleShell({super.key, required this.role, required this.shell});

  final Role role;
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final onFirstTab = shell.currentIndex == 0;
    // Back from any other tab goes to the first one; from the first tab it
    // takes two backs to leave the app.
    return ExitOnDoubleBack(
      enabled: onFirstTab,
      child: PopScope(
        canPop: onFirstTab,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && !onFirstTab) shell.goBranch(0);
        },
        child: Scaffold(
          // Content scrolls behind the floating dock.
          extendBody: true,
          body: shell,
          bottomNavigationBar: RsNavDock(
            destinations: destinationsFor(context, role),
            selectedIndex: shell.currentIndex,
            onSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
          ),
        ),
      ),
    );
  }
}

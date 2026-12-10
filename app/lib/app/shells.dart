import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import 'settings.dart';

/// Each role gets its own four tabs, never a shared menu with items hidden.
List<NavigationDestination> destinationsFor(BuildContext context, Role role) {
  final l = context.l10n;
  // Outline when idle, filled when you're there.
  NavigationDestination tab(IconData icon, IconData selected, String label) =>
      NavigationDestination(
          icon: Icon(icon), selectedIcon: Icon(selected), label: label);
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
  Widget build(BuildContext context) => Scaffold(
        body: shell,
        bottomNavigationBar: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
              border: Border(top: BorderSide(color: context.rs.line))),
          child: NavigationBar(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: (i) =>
                shell.goBranch(i, initialLocation: i == shell.currentIndex),
            destinations: destinationsFor(context, role),
          ),
        ),
      );
}

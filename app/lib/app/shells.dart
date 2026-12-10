import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import 'settings.dart';

/// Each role gets its own four tabs, never a shared menu with items hidden.
List<NavigationDestination> destinationsFor(BuildContext context, Role role) {
  final l = context.l10n;
  NavigationDestination tab(IconData icon, String label) =>
      NavigationDestination(icon: Icon(icon), label: label);
  return switch (role) {
    Role.owner => [
        tab(Icons.home_outlined, l.tabHome),
        tab(Icons.apartment_outlined, l.tabUnits),
        tab(Icons.payments_outlined, l.tabMoney),
        tab(Icons.menu, l.tabMore),
      ],
    Role.staff => [
        tab(Icons.today_outlined, l.tabToday),
        tab(Icons.build_outlined, l.tabIssues),
        tab(Icons.edit_note, l.tabRecord),
        tab(Icons.menu, l.tabMore),
      ],
    Role.tenant => [
        tab(Icons.home_outlined, l.tabHome),
        tab(Icons.receipt_long_outlined, l.tabBills),
        tab(Icons.build_outlined, l.tabIssues),
        tab(Icons.menu, l.tabMore),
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
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: (i) =>
              shell.goBranch(i, initialLocation: i == shell.currentIndex),
          destinations: destinationsFor(context, role),
        ),
      );
}

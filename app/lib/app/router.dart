import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../features/auth/auth_screens.dart';
import '../features/onboarding/onboarding_screen.dart';
import 'page.dart';
import 'settings.dart';
import 'shells.dart';

final initialLocationProvider = Provider<String>((ref) => '/welcome');

const tabPaths = {
  Role.owner: ['home', 'units', 'money', 'more'],
  Role.staff: ['today', 'issues', 'record', 'more'],
  Role.tenant: ['home', 'bills', 'issues', 'more'],
};

String homeOf(Role role) => '/${role.name}/${tabPaths[role]!.first}';

Widget _tab(Role role, String name) => Builder(
    builder: (context) => RsPage(
        title: destinationsFor(context, role)[tabPaths[role]!.indexOf(name)]
            .label,
        children: [Note(context.l10n.tagline)]));

StatefulShellRoute _shell(Role role, Map<String, Widget> screens) =>
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => RoleShell(role: role, shell: shell),
      branches: [
        for (final path in tabPaths[role]!)
          StatefulShellBranch(routes: [
            GoRoute(
              path: '/${role.name}/$path',
              builder: (_, _) => screens[path] ?? _tab(role, path),
            ),
          ]),
      ],
    );

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: ref.watch(initialLocationProvider),
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/signin', builder: (_, _) => const SignInScreen()),
      GoRoute(path: '/role', builder: (_, _) => const RoleScreen()),
      GoRoute(
          path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      _shell(Role.owner, const {}),
      _shell(Role.staff, const {}),
      _shell(Role.tenant, const {}),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

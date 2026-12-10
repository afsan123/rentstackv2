import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/theme.dart';
import '../features/auth/auth_screens.dart';
import '../features/billing/bill_detail_screen.dart';
import '../features/billing/billing_run_screen.dart';
import '../features/billing/receipt_screen.dart';
import '../features/issues/issue_detail_screen.dart';
import '../features/issues/issue_list_screen.dart';
import '../features/issues/report_issue_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/owner/home_screen.dart';
import '../features/owner/money_screen.dart';
import '../features/owner/more_screen.dart';
import '../features/owner/payment_channels_screen.dart';
import '../features/owner/report_screen.dart';
import '../features/owner/staff_list_screen.dart';
import '../features/owner/tenancy_form_screen.dart';
import '../features/owner/units_screen.dart';
import '../features/staff/record_cash_screen.dart';
import '../features/staff/today_screen.dart';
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
      GoRoute(
          path: '/bill/:id',
          builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!)),
      GoRoute(
          path: '/receipt/:number',
          builder: (_, s) =>
              ReceiptScreen(number: s.pathParameters['number']!)),
      GoRoute(
          path: '/billing-run', builder: (_, _) => const BillingRunScreen()),
      GoRoute(path: '/report', builder: (_, _) => const ReportScreen()),
      GoRoute(
          path: '/channels',
          builder: (_, _) => const PaymentChannelsScreen()),
      GoRoute(path: '/staff-list', builder: (_, _) => const StaffListScreen()),
      GoRoute(
          path: '/tenancy/:unitId',
          builder: (_, s) =>
              TenancyFormScreen(unitId: s.pathParameters['unitId']!)),
      _shell(Role.owner, const {
        'home': OwnerHomeScreen(),
        'units': UnitsScreen(),
        'money': MoneyScreen(),
        'more': MoreScreen(),
      }),
      GoRoute(path: '/issues', builder: (_, _) => const IssueListScreen()),
      GoRoute(
          path: '/report-issue',
          builder: (_, _) => const ReportIssueScreen()),
      GoRoute(
          path: '/issue/:id',
          builder: (_, s) =>
              IssueDetailScreen(issueId: s.pathParameters['id']!)),
      _shell(Role.staff, const {
        'today': TodayScreen(),
        'issues': IssueListScreen(),
        'record': RecordCashScreen(),
        'more': MoreScreen(),
      }),
      _shell(Role.tenant,
          const {'issues': IssueListScreen(), 'more': MoreScreen()}),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../design/widgets/rs_tab_pages.dart';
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
import '../features/tenant/bills_screen.dart';
import '../features/tenant/home_screen.dart';
import 'settings.dart';
import 'shells.dart';

final initialLocationProvider = Provider<String>((ref) => '/welcome');

const tabPaths = {
  Role.owner: ['home', 'units', 'money', 'more'],
  Role.staff: ['today', 'issues', 'record', 'more'],
  Role.tenant: ['home', 'bills', 'issues', 'more'],
};

String homeOf(Role role) => '/${role.name}/${tabPaths[role]!.first}';

StatefulShellRoute _shell(Role role, Map<String, Widget> screens) =>
    StatefulShellRoute(
      builder: (context, state, shell) => RoleShell(role: role, shell: shell),
      // Keeps every tab alive, and crossfades when you switch.
      navigatorContainerBuilder: (context, shell, children) =>
          RsTabPages(index: shell.currentIndex, children: children),
      branches: [
        for (final path in tabPaths[role]!)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/${role.name}/$path',
                builder: (_, _) => screens[path]!,
              ),
            ],
          ),
      ],
    );

/// Screens a signed-out person may see.
const _openPaths = {'/welcome', '/signin'};

final routerProvider = Provider<GoRouter>((ref) {
  final live = ref.watch(appModeProvider) == AppMode.live;
  final auth = ref.watch(authRepoProvider);
  // Re-run the redirect whenever someone signs in or out.
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: ref.watch(initialLocationProvider),
    refreshListenable: refresh,
    // Demo has no accounts, so it never redirects.
    redirect: !live
        ? null
        : (context, state) {
            final signedIn = auth.current != null;
            final open = _openPaths.contains(state.uri.path);
            if (!signedIn && !open) return '/welcome';
            if (signedIn && open) return '/role';
            return null;
          },
    routes: [
      GoRoute(path: '/welcome', builder: (_, _) => const WelcomeScreen()),
      GoRoute(path: '/signin', builder: (_, _) => const SignInScreen()),
      GoRoute(
        path: '/role',
        builder: (_, s) =>
            RoleScreen(autoOpen: s.uri.queryParameters['switch'] != '1'),
      ),
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(
        path: '/bill/:id',
        builder: (_, s) => BillDetailScreen(billId: s.pathParameters['id']!),
      ),
      GoRoute(
        path: '/receipt/:number',
        builder: (_, s) => ReceiptScreen(number: s.pathParameters['number']!),
      ),
      GoRoute(
        path: '/billing-run',
        builder: (_, _) => const BillingRunScreen(),
      ),
      GoRoute(path: '/report', builder: (_, _) => const ReportScreen()),
      GoRoute(
        path: '/channels',
        builder: (_, _) => const PaymentChannelsScreen(),
      ),
      GoRoute(path: '/staff-list', builder: (_, _) => const StaffListScreen()),
      GoRoute(
        path: '/tenancy/:unitId',
        builder: (_, s) =>
            TenancyFormScreen(unitId: s.pathParameters['unitId']!),
      ),
      _shell(Role.owner, const {
        'home': OwnerHomeScreen(),
        'units': UnitsScreen(),
        'money': MoneyScreen(),
        'more': MoreScreen(),
      }),
      GoRoute(path: '/issues', builder: (_, _) => const IssueListScreen()),
      GoRoute(
        path: '/report-issue',
        builder: (_, _) => const ReportIssueScreen(),
      ),
      GoRoute(
        path: '/issue/:id',
        builder: (_, s) => IssueDetailScreen(issueId: s.pathParameters['id']!),
      ),
      _shell(Role.staff, const {
        'today': TodayScreen(),
        'issues': IssueListScreen(),
        'record': RecordCashScreen(),
        'more': MoreScreen(),
      }),
      _shell(Role.tenant, const {
        'home': TenantHomeScreen(),
        'bills': TenantBillsScreen(),
        'issues': IssueListScreen(),
        'more': MoreScreen(),
      }),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

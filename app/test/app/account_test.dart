import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/app/router.dart';
import 'package:rentstack/app/settings.dart';
import 'package:rentstack/data/providers.dart';
import 'package:rentstack/domain/account.dart';

import '../helpers.dart';
import 'auth_test.dart' show FakeAuth;

class FakeAccounts implements AccountRepository {
  FakeAccounts({this.roles = const [], List<PendingInvite>? invites})
    : _invites = [...?invites];
  List<Membership> roles;
  final List<PendingInvite> _invites;
  final created = <String>[];
  final accepted = <String>[];
  final invited =
      <
        ({
          AccountRole role,
          String? phone,
          String? email,
          List<String> propertyIds,
        })
      >[];
  bool rejectAccept = false;

  @override
  Future<List<Membership>> memberships() async => roles;

  @override
  Future<List<PendingInvite>> invites() async => [..._invites];

  @override
  Future<String> createOrganization(String name) async {
    created.add(name);
    return 'org-new';
  }

  @override
  Future<void> acceptInvite(String id) async {
    if (rejectAccept) throw const AccountException(AccountFailure.rejected);
    accepted.add(id);
    final i = _invites.firstWhere((i) => i.id == id);
    _invites.removeWhere((i) => i.id == id);
    roles = [
      ...roles,
      Membership(orgId: 'org-1', role: i.role, orgName: i.orgName),
    ];
  }

  @override
  Future<void> inviteMember({
    required String orgId,
    required AccountRole role,
    String? phone,
    String? email,
    List<String> propertyIds = const [],
  }) async => invited.add((
    role: role,
    phone: phone,
    email: email,
    propertyIds: propertyIds,
  ));
}

void main() {
  String where(ProviderContainer c) =>
      c.read(routerProvider).routerDelegate.currentConfiguration.uri.path;

  List<Override> live(FakeAccounts accounts) {
    final auth = FakeAuth()..signInNow();
    return [
      appModeProvider.overrideWithValue(AppMode.live),
      authRepoProvider.overrideWithValue(auth),
      accountRepoProvider.overrideWithValue(accounts),
    ];
  }

  final invite = PendingInvite(
    id: 'inv-1',
    orgName: 'Noor House',
    role: AccountRole.staff,
    expiresAt: DateTime(2027),
  );

  testWidgets('one role opens straight away and remembers the organization', (
    tester,
  ) async {
    final accounts = FakeAccounts(
      roles: const [
        Membership(
          orgId: 'org-1',
          role: AccountRole.manager,
          orgName: 'Noor House',
        ),
      ],
    );
    final c = await pumpApp(
      tester,
      location: '/role',
      overrides: live(accounts),
    );
    expect(where(c), '/owner/home');
    expect(c.read(activeOrgProvider), 'org-1');
    expect(c.read(settingsProvider).role, Role.owner);
  });

  testWidgets('Switch role does not bounce a single role straight back', (
    tester,
  ) async {
    final accounts = FakeAccounts(
      roles: const [Membership(orgId: 'org-1', role: AccountRole.owner)],
    );
    final c = await pumpApp(
      tester,
      location: '/role?switch=1',
      overrides: live(accounts),
    );
    expect(where(c), '/role');
    expect(find.text('Owner or manager'), findsOneWidget);
  });

  testWidgets('several roles are listed, and only the ones the person has', (
    tester,
  ) async {
    final accounts = FakeAccounts(
      roles: const [
        Membership(
          orgId: 'org-1',
          role: AccountRole.owner,
          orgName: 'Noor House',
        ),
        Membership(orgId: 'org-2', role: AccountRole.tenant),
      ],
    );
    await pumpApp(tester, location: '/role', overrides: live(accounts));
    expect(find.text('Owner or manager'), findsOneWidget);
    expect(find.text('Noor House'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
    expect(find.text('Caretaker'), findsNothing);
  });

  testWidgets('a new person with nothing is told how to get started', (
    tester,
  ) async {
    await pumpApp(tester, location: '/role', overrides: live(FakeAccounts()));
    expect(find.textContaining('not part of any building'), findsOneWidget);
    expect(find.text('Set up a new building'), findsOneWidget);
  });

  testWidgets('accepting an invitation adds the role', (tester) async {
    final accounts = FakeAccounts(invites: [invite]);
    await pumpApp(tester, location: '/role', overrides: live(accounts));
    expect(find.text('Invitations'), findsOneWidget);
    expect(find.text('Noor House'), findsOneWidget);
    await tapOn(tester, find.text('Accept'));
    expect(accounts.accepted, ['inv-1']);
  });

  testWidgets('an invitation that is no longer valid says so', (tester) async {
    final accounts = FakeAccounts(invites: [invite])..rejectAccept = true;
    await pumpApp(tester, location: '/role', overrides: live(accounts));
    await tapOn(tester, find.text('Accept'));
    expect(find.text('This invitation is no longer valid.'), findsOneWidget);
  });

  testWidgets('demo still lists all three roles', (tester) async {
    await pumpApp(tester, location: '/role');
    expect(find.text('Owner or manager'), findsOneWidget);
    expect(find.text('Caretaker'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
  });

  testWidgets('first building creates the organization', (tester) async {
    final accounts = FakeAccounts();
    final c = await pumpApp(
      tester,
      location: '/onboarding',
      overrides: [
        ...live(accounts),
        // The database is not reachable here; any property store will do.
        propertyRepoProvider.overrideWith(
          (ref) => ref.watch(demoStoreProvider),
        ),
      ],
    );
    await tester.enterText(find.byKey(const Key('buildingName')), 'Noor House');
    await tester.enterText(find.byKey(const Key('area')), 'Mirpur');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Next'));
    await tapOn(tester, find.text('Next'));
    await tester.enterText(find.byKey(const Key('defaultRent')), '18500');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Finish setup'));
    expect(accounts.created, ['Noor House']);
    expect(c.read(activeOrgProvider), 'org-new');
  });

  testWidgets('an owner invites a caretaker by phone', (tester) async {
    final accounts = FakeAccounts(
      roles: const [Membership(orgId: 'org-1', role: AccountRole.owner)],
    );
    final c = await pumpApp(
      tester,
      location: '/staff-list',
      role: Role.owner,
      overrides: [
        ...live(accounts),
        propertyRepoProvider.overrideWith(
          (ref) => ref.watch(demoStoreProvider),
        ),
      ],
    );
    c.read(activeOrgProvider.notifier).set('org-1');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Invite someone'));
    await tester.enterText(find.byType(TextField), '01712345678');
    await tester.pumpAndSettle();
    await tapOn(tester, find.text('Save invitation'));
    expect(accounts.invited.single.role, AccountRole.staff);
    expect(accounts.invited.single.phone, '+8801712345678');
    // Caretakers are given buildings: all of them unless unticked.
    expect(accounts.invited.single.propertyIds, isNotEmpty);
    expect(find.text('Invitation saved.'), findsOneWidget);
  });
}

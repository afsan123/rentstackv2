import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;

import '../core/clock.dart';
import '../domain/account.dart';
import '../domain/auth.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import 'auth/demo_account_repository.dart';
import 'auth/demo_auth_repository.dart';
import 'auth/supabase_account_repository.dart';
import 'auth/supabase_auth_repository.dart';
import 'demo/demo_store.dart';
import 'supabase/empty_repositories.dart';
import 'supabase/supabase_billing_repository.dart';
import 'supabase/supabase_payment_repository.dart';
import 'supabase/supabase_property_repository.dart';

/// Demo keeps everything in memory and signs in with any code. Live signs in
/// through Supabase. `main` chooses live; tests and `RENTSTACK_DEMO=true`
/// stay on demo.
enum AppMode { demo, live }

final appModeProvider = Provider<AppMode>((ref) => AppMode.demo);

final authRepoProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(appModeProvider) == AppMode.live) {
    return SupabaseAuthRepository(Supabase.instance.client.auth);
  }
  final repo = DemoAuthRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

final accountRepoProvider = Provider<AccountRepository>((ref) {
  if (ref.watch(appModeProvider) == AppMode.live) {
    return SupabaseAccountRepository(Supabase.instance.client);
  }
  return DemoAccountRepository();
});

/// What the signed-in person belongs to and may join. Re-read after a
/// change with `ref.invalidate(accountProvider)`.
final accountProvider = FutureProvider<
    ({List<Membership> memberships, List<PendingInvite> invites})>((ref) async {
  // Signing out and in as someone else must not show the last person's data.
  ref.watch(sessionProvider);
  final repo = ref.watch(accountRepoProvider);
  final memberships = await repo.memberships();
  final invites = await repo.invites();
  return (memberships: memberships, invites: invites);
});

/// The organization the person is working in right now. Null before they
/// pick a role or create a building.
class ActiveOrg extends Notifier<String?> {
  @override
  String? build() => null;
  void set(String? orgId) => state = orgId;
}

final activeOrgProvider = NotifierProvider<ActiveOrg, String?>(ActiveOrg.new);

/// The signed-in user, or null. Starts with whoever is signed in already.
final sessionProvider = StreamProvider<AuthUser?>((ref) async* {
  final repo = ref.watch(authRepoProvider);
  yield repo.current;
  yield* repo.watch();
});

final demoStoreProvider = Provider<DemoStore>((ref) {
  final store = DemoStore.seeded(ref.watch(clockProvider));
  ref.onDispose(store.dispose);
  return store;
});

// Later phases replace these one at a time. Live mode already reads
// properties and bills from Supabase; payments and issues stay empty there
// until their phases land, so nobody sees demo data next to real buildings.
final propertyRepoProvider = Provider<PropertyRepository>((ref) {
  if (ref.watch(appModeProvider) != AppMode.live) {
    return ref.watch(demoStoreProvider);
  }
  final org = ref.watch(activeOrgProvider);
  if (org == null) return EmptyPropertyRepository();
  final repo = SupabasePropertyRepository(
    Supabase.instance.client,
    org,
    ref.watch(clockProvider),
  );
  ref.onDispose(repo.dispose);
  return repo;
});
final billingRepoProvider = Provider<BillingRepository>((ref) {
  if (ref.watch(appModeProvider) != AppMode.live) {
    return ref.watch(demoStoreProvider);
  }
  final org = ref.watch(activeOrgProvider);
  if (org == null) return EmptyBillingRepository();
  final repo = SupabaseBillingRepository(Supabase.instance.client, org);
  ref.onDispose(repo.dispose);
  return repo;
});
final paymentRepoProvider = Provider<PaymentRepository>((ref) {
  if (ref.watch(appModeProvider) != AppMode.live) {
    return ref.watch(demoStoreProvider);
  }
  final org = ref.watch(activeOrgProvider);
  if (org == null) return EmptyPaymentRepository();
  final repo = SupabasePaymentRepository(Supabase.instance.client, org);
  ref.onDispose(repo.dispose);
  return repo;
});
final issueRepoProvider = Provider<IssueRepository>((ref) =>
    ref.watch(appModeProvider) == AppMode.live
        ? EmptyIssueRepository()
        : ref.watch(demoStoreProvider));

final buildingsProvider = StreamProvider<List<Building>>(
    (ref) => ref.watch(propertyRepoProvider).watchBuildings());
final unitsProvider = StreamProvider<List<Unit>>(
    (ref) => ref.watch(propertyRepoProvider).watchUnits());
final tenanciesProvider = StreamProvider<List<Tenancy>>(
    (ref) => ref.watch(propertyRepoProvider).watchTenancies());
final billsProvider = StreamProvider<List<Bill>>(
    (ref) => ref.watch(billingRepoProvider).watchBills());
final claimsProvider = StreamProvider<List<Claim>>(
    (ref) => ref.watch(paymentRepoProvider).watchClaims());
final receiptsProvider = StreamProvider<List<Receipt>>(
    (ref) => ref.watch(paymentRepoProvider).watchReceipts());
final issuesProvider = StreamProvider<List<Issue>>(
    (ref) => ref.watch(issueRepoProvider).watchIssues());
final queuedProvider =
    StreamProvider<int>((ref) => ref.watch(demoStoreProvider).watchQueued());

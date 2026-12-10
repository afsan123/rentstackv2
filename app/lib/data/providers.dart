import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/clock.dart';
import '../domain/models.dart';
import '../domain/repositories.dart';
import 'demo/demo_store.dart';

final demoStoreProvider = Provider<DemoStore>((ref) {
  final store = DemoStore.seeded(ref.watch(clockProvider));
  ref.onDispose(store.dispose);
  return store;
});

// Later phases replace these one at a time.
final propertyRepoProvider =
    Provider<PropertyRepository>((ref) => ref.watch(demoStoreProvider));
final billingRepoProvider =
    Provider<BillingRepository>((ref) => ref.watch(demoStoreProvider));
final paymentRepoProvider =
    Provider<PaymentRepository>((ref) => ref.watch(demoStoreProvider));
final issueRepoProvider =
    Provider<IssueRepository>((ref) => ref.watch(demoStoreProvider));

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

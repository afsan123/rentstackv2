// Runs against a local Supabase stack, and is skipped otherwise:
//   pnpm db:reset && pnpm db:start:api
//   SMS_PROVIDER=log supabase functions serve deliver-sms   (or --env-file with it)
// Without SMS_PROVIDER=log the billing step still bills, but sentAt stays
// null and the sentAt assertion below fails.
//   LIVE_SUPABASE_URL=http://127.0.0.1:54321 LIVE_SUPABASE_KEY=<publishable key> \
//     flutter test test/live
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rentstack/data/auth/supabase_account_repository.dart';
import 'package:rentstack/data/auth/supabase_auth_repository.dart';
import 'package:rentstack/data/supabase/supabase_billing_repository.dart';
import 'package:rentstack/data/supabase/supabase_property_repository.dart';
import 'package:rentstack/domain/account.dart';
import 'package:rentstack/domain/auth.dart';
import 'package:rentstack/domain/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final _url = Platform.environment['LIVE_SUPABASE_URL'];
final _key = Platform.environment['LIVE_SUPABASE_KEY'];

SupabaseClient _client() => SupabaseClient(_url!, _key!);

void main() {
  final skip = _url == null || _key == null
      ? 'set LIVE_SUPABASE_URL and LIVE_SUPABASE_KEY to run against a local stack'
      : null;

  // flutter_test blocks real HTTP; this test talks to a local server.
  setUpAll(() => HttpOverrides.global = null);

  test('sign in, build, read back, and keep strangers out', () async {
    // Owner signs in with a test number (fixed code 123456 on the local stack).
    final owner = _client();
    final auth = SupabaseAuthRepository(owner.auth);
    final phone = const PhoneTarget('+8801729530153');
    await auth.sendCode(phone);
    final user = await auth.verifyCode(phone, '123456');
    expect(user.phone, '+8801729530153');

    // A wrong code is refused with the right reason.
    await expectLater(
      auth.verifyCode(phone, '000000'),
      throwsA(
        isA<SignInException>().having(
          (e) => e.kind,
          'kind',
          SignInFailure.wrongCode,
        ),
      ),
    );

    final accounts = SupabaseAccountRepository(owner);
    expect(await accounts.memberships(), isEmpty);
    final org = await accounts.createOrganization('Live Test Org');
    final roles = await accounts.memberships();
    expect(roles.single.role, AccountRole.owner);
    expect(roles.single.orgName, 'Live Test Org');

    final repo = SupabasePropertyRepository(owner, org, DateTime.now);
    final id = await repo.createBuilding(
      'Noor House',
      'Mirpur',
      2,
      2,
      1850000,
      rents: {'2B': 2000000},
    );

    final buildings = await repo.watchBuildings().first;
    expect(buildings.single.id, id);
    expect(buildings.single.name, 'Noor House');

    final units = await repo.watchUnits(buildingId: id).first;
    expect(units.map((u) => u.code), ['1A', '1B', '2A', '2B']);
    expect(units.firstWhere((u) => u.code == '2B').rent, 2000000);
    expect(units.every((u) => u.occupancy == Occupancy.vacant), isTrue);

    final unit = units.first;
    await repo.updateUnitRent(unit.id, 1900000);
    expect(
      (await repo.watchUnits(buildingId: id).first)
          .firstWhere((u) => u.id == unit.id)
          .rent,
      1900000,
    );

    await repo.saveTenancy(
      Tenancy(
        id: '',
        unitId: unit.id,
        tenantName: 'Rahim',
        phone: '+8801712345678',
        rent: 1900000,
      ),
    );
    final tenancy = (await repo.watchTenancy(unit.id).first)!;
    expect(tenancy.tenantName, 'Rahim');
    expect(
      (await repo.watchUnits(buildingId: id).first)
          .firstWhere((u) => u.id == unit.id)
          .occupancy,
      Occupancy.occupied,
    );

    // Saving again edits the same tenancy instead of adding a second.
    await repo.saveTenancy(
      Tenancy(
        id: '',
        unitId: unit.id,
        tenantName: 'Rahim Uddin',
        phone: '+8801712345678',
        rent: 1950000,
      ),
    );
    final all = await repo.watchTenancies().first;
    expect(all.single.tenantName, 'Rahim Uddin');
    expect(all.single.rent, 1950000);

    // The ledger: an overpayment shows up as the tenant's advance.
    final client = owner;
    await client.rpc(
      'post_charges',
      params: {'p_tenancy': all.single.id, 'p_period': '2026-12-01'},
    );
    await client.rpc(
      'post_payment',
      params: {
        'p_tenancy': all.single.id,
        'p_amount': 2000000,
        'p_ref': 'live-test-1',
      },
    );
    expect((await repo.watchTenancies().first).single.advance, 50000);

    // Billing: send this month's bills, read them back, then adjust one.
    final billing = SupabaseBillingRepository(owner, org);
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final preview = await billing.preview(month);
    // post_charges above may have billed this month already; send is safe.
    final result = await billing.send(month);
    expect(result.missingPhone, isEmpty);
    final billed = await billing.watchBills(period: month).first;
    expect(billed, isNotEmpty);
    expect(
      preview.lines.length,
      lessThanOrEqualTo(billed.length),
    );
    final bill = billed.first;
    expect(bill.items.first.kind, BillItemKind.rent);
    expect(bill.sentAt, isNotNull);
    final again = await billing.send(month);
    expect(again.sent, 0);
    expect(again.missingPhone, isEmpty);
    await billing.addAdjustment(bill.id, 'Late fee', 50000);
    final adjusted = (await billing.watchBills(period: month).first)
        .firstWhere((b) => b.id == bill.id);
    expect(adjusted.items.last.kind, BillItemKind.adjustment);
    expect(adjusted.items.last.note, 'Late fee');
    expect(adjusted.total, bill.total + 50000);
    billing.dispose();

    // Someone else, signed in, asking for the same organization gets nothing.
    final stranger = _client();
    final strangerAuth = SupabaseAuthRepository(stranger.auth);
    const other = PhoneTarget('+8801970279556');
    await strangerAuth.sendCode(other);
    await strangerAuth.verifyCode(other, '123456');
    final peek = SupabasePropertyRepository(stranger, org, DateTime.now);
    expect(await peek.watchBuildings().first, isEmpty);
    expect(await peek.watchUnits().first, isEmpty);
    expect(await peek.watchTenancies().first, isEmpty);
    await expectLater(
      peek.createBuilding('Sneaky', 'X', 1, 1, 100),
      throwsA(isA<PostgrestException>()),
    );

    // The invite round trip: the owner invites the stranger as a caretaker.
    await accounts.inviteMember(
      orgId: org,
      role: AccountRole.staff,
      phone: '+8801970279556',
      propertyIds: [id],
    );
    final strangerAccounts = SupabaseAccountRepository(stranger);
    final pending = await strangerAccounts.invites();
    expect(pending.single.orgName, 'Live Test Org');
    expect(pending.single.role, AccountRole.staff);
    await strangerAccounts.acceptInvite(pending.single.id);
    expect(
      (await strangerAccounts.memberships()).single.role,
      AccountRole.staff,
    );
    // Now a caretaker: sees the building, but not the tenant's name or phone.
    expect((await peek.watchBuildings().first).single.name, 'Noor House');
    expect(await peek.watchTenancies().first, isEmpty);

    peek.dispose();
    repo.dispose();
  }, skip: skip);
}

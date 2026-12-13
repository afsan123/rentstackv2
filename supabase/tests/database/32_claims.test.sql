-- Payment claims: a tenant submits "I paid" from the bill link as anon.
-- The token rules match get_bill_by_token; a TrxID is unique per
-- organization and channel in the database; a rejected claim frees it.
begin;
select plan(38);

select tests.seed_two_orgs();
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, service_charge, due_day, started_on)
values (tests.id('ten_f'), tests.id('org_a'), tests.id('unit_a2_101'), 'Fifo', '+8801712345678',
  1850000, 200000, 10, '2026-01-01');
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_r'), tests.id('org_a'), tests.id('unit_a1_102'), 'Rent only', 1000000, '2026-01-01');

select tests.authenticate_as('owner_a');
select public.post_charges(tests.id('ten_f'), '2026-03-01');
select public.post_charges(tests.id('ten_r'), '2026-03-01');
select tests.authenticate_as('owner_b');
select public.post_charges(tests.id('ten_b1_101'), '2026-03-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_' || t.k), t.org, t.ten, '2026-03-01', '2026-03-10', e.id
from (values ('f', tests.id('org_a'), tests.id('ten_f')),
             ('r', tests.id('org_a'), tests.id('ten_r')),
             ('b', tests.id('org_b'), tests.id('ten_b1_101'))) as t(k, org, ten)
join public.journal_entries e on e.tenancy_id = t.ten and e.kind = 'charge'
  and e.period = '2026-03-01';

create temp table tok (k text primary key, token text) on commit drop;
grant select on tok to anon, authenticated;
insert into tok values
  ('f', private.new_bill_link(tests.id('org_a'), tests.id('bill_f'))),
  ('r', private.new_bill_link(tests.id('org_a'), tests.id('bill_r'))),
  ('b', private.new_bill_link(tests.id('org_b'), tests.id('bill_b'))),
  ('exp', private.new_bill_link(tests.id('org_a'), tests.id('bill_r'))),
  ('rev', private.new_bill_link(tests.id('org_a'), tests.id('bill_r')));
update public.bill_links set expires_at = now() - interval '1 second'
  where token_hash = extensions.digest((select token from tok where k = 'exp'), 'sha256');
update public.bill_links set revoked_at = now()
  where token_hash = extensions.digest((select token from tok where k = 'rev'), 'sha256');
create temp table ids (k text primary key, id uuid) on commit drop;
grant select, insert on ids to anon, authenticated;

select is(has_function_privilege('anon', 'public.submit_payment_claim(text, text, bigint, text, text)', 'execute'),
  true, 'anon can execute submit_payment_claim');
select is(has_function_privilege('public', 'public.submit_payment_claim(text, text, bigint, text, text)', 'execute'),
  false, 'public cannot');
select is(has_table_privilege('anon', 'public.payment_claims', 'select'), false,
  'anon holds no privilege on payment_claims');

select tests.authenticate_as_anon();

-- A good claim
insert into ids select 'c1', public.submit_payment_claim(
  (select token from tok where k = 'f'), 'bkash', 500000, ' bk 123x ', null);
select tests.clear_authentication();
select is((select count(*)::int from public.payment_claims where id = (select id from ids where k = 'c1')), 1,
  'a good claim is stored');
select is((select trx_norm from public.payment_claims where id = (select id from ids where k = 'c1')),
  'BK123X', 'the TrxID is normalised: no spaces, upper case');
select is((select state || '/' || source || '/' || amount::text from public.payment_claims
  where id = (select id from ids where k = 'c1')), 'submitted/tenant/500000',
  'it is submitted, from the tenant, for the amount');
select is((select org_id from public.payment_claims where id = (select id from ids where k = 'c1')),
  tests.id('org_a'), 'and belongs to the bill''s organization');
select is((select count(*)::int from public.journal_entries where kind = 'payment'), 0,
  'nothing reaches the books before the owner confirms');

select tests.authenticate_as_anon();
select is((select has_pending_claim from public.get_bill_by_token((select token from tok where k = 'f'))),
  true, 'the bill page now shows a pending claim');

-- One claim at a time
select throws_ok(format($$ select public.submit_payment_claim(%L, 'nagad', 100, 'N1', null) $$,
  (select token from tok where k = 'f')), '23505', 'claim_pending', 'a second pending claim on the bill is refused');

-- Rocket is accepted
insert into ids select 'c2', public.submit_payment_claim(
  (select token from tok where k = 'r'), 'rocket', 400000, 'RK777', null);
select tests.clear_authentication();
select is((select channel from public.payment_claims where id = (select id from ids where k = 'c2')),
  'rocket', 'rocket is accepted');

-- Cash needs who it was paid to, and has no TrxID
select tests.authenticate_as_anon();
select throws_ok(format($$ select public.submit_payment_claim(%L, 'cash', 100, 'ignored', '') $$,
  (select token from tok where k = 'b')), '22023', 'invalid_claim', 'a cash claim must say who was paid');

-- The TrxID rule
-- c2 holds RK777 on rocket in org A. Free the bill so another claim can be made.
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'wrong amount'
  where id = (select id from ids where k = 'c2');
select tests.authenticate_as_anon();
-- the rejected claim freed its TrxID, so the same TrxID can be resubmitted
insert into ids select 'c3', public.submit_payment_claim(
  (select token from tok where k = 'r'), 'rocket', 1000000, 'rk 777', null);
select ok((select id from ids where k = 'c3') is not null, 'a rejected claim frees its TrxID');
select tests.clear_authentication();
-- c3 now holds RK777. A claim on bill f cannot reuse it on rocket, however it is typed.
update public.payment_claims set state = 'rejected', reject_reason = 'x'
  where id = (select id from ids where k = 'c1');
select tests.authenticate_as_anon();
select throws_ok(format($$ select public.submit_payment_claim(%L, 'rocket', 100, 'RK 777', null) $$,
  (select token from tok where k = 'f')), '23505', 'duplicate_trx',
  'the same TrxID on the same channel in the same organization is refused, case and spaces aside');
select lives_ok(format($$ select public.submit_payment_claim(%L, 'nagad', 100, 'RK777', null) $$,
  (select token from tok where k = 'f')), 'the same TrxID on another channel is a different payment');
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x'
  where bill_id = tests.id('bill_f') and state = 'submitted';
select tests.authenticate_as_anon();
select lives_ok(format($$ select public.submit_payment_claim(%L, 'rocket', 100, 'RK777', null) $$,
  (select token from tok where k = 'b')), 'the same TrxID in another organization is allowed');

-- Bank transfers may have no TrxID; two blank ones never collide
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x' where state = 'submitted';
select tests.authenticate_as_anon();
select lives_ok(format($$ select public.submit_payment_claim(%L, 'bank', 100, null, null) $$,
  (select token from tok where k = 'f')), 'a bank claim needs no TrxID');
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x' where state = 'submitted';
select tests.authenticate_as_anon();
select lives_ok(format($$ select public.submit_payment_claim(%L, 'bank', 100, null, null) $$,
  (select token from tok where k = 'f')), 'and a second one without a TrxID does not collide');

-- Bad claims
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x' where state = 'submitted';
select tests.authenticate_as_anon();
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 0, 'T1', null) $$,
  (select token from tok where k = 'f')), '22023', 'invalid_claim', 'a zero amount is refused');
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 100, '   ', null) $$,
  (select token from tok where k = 'f')), '22023', 'invalid_claim', 'a mobile-wallet claim needs a TrxID');
select throws_ok(format($$ select public.submit_payment_claim(%L, 'paypal', 100, 'T1', null) $$,
  (select token from tok where k = 'f')), '22023', 'invalid_claim', 'an unknown channel is refused');
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 2050001, 'T2', null) $$,
  (select token from tok where k = 'f')), '22023', 'amount_exceeds_owed', 'more than is owed is refused');
select lives_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 2050000, 'T3', null) $$,
  (select token from tok where k = 'f')), 'exactly what is owed is accepted');

-- Nothing owed
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x' where state = 'submitted';
select tests.authenticate_as('owner_a');
select public.post_payment(tests.id('ten_f'), 2050000, 'paid-in-full', '2026-03-05');
select tests.authenticate_as_anon();
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 100, 'T4', null) $$,
  (select token from tok where k = 'f')), '22023', 'nothing_owed', 'a bill that is paid in full takes no claim');

-- Every unusable token is the same not_found
select throws_ok($$ select public.submit_payment_claim(null, 'bkash', 100, 'T5', null) $$,
  'P0002', 'not_found', 'a null token');
select throws_ok($$ select public.submit_payment_claim('abc', 'bkash', 100, 'T5', null) $$,
  'P0002', 'not_found', 'a short token');
select throws_ok($$ select public.submit_payment_claim(repeat('0', 64), 'bkash', 100, 'T5', null) $$,
  'P0002', 'not_found', 'an unknown token');
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 100, 'T5', null) $$,
  (select token from tok where k = 'exp')), 'P0002', 'not_found', 'an expired token');
select throws_ok(format($$ select public.submit_payment_claim(%L, 'bkash', 100, 'T5', null) $$,
  (select token from tok where k = 'rev')), 'P0002', 'not_found', 'a revoked token');

-- A signed-in tenant submits from the app, without a link
select is(has_function_privilege('anon', 'public.submit_my_claim(uuid, text, bigint, text, text)', 'execute'), false,
  'anon cannot execute submit_my_claim');
select tests.clear_authentication();
update public.payment_claims set state = 'rejected', reject_reason = 'x' where state = 'submitted';
-- tenant_a is the tenant of ten_a1_101; give them a March bill
select tests.authenticate_as('owner_a');
select public.post_charges(tests.id('ten_a1_101'), '2026-03-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_own'), e.org_id, e.tenancy_id, '2026-03-01', '2026-03-10', e.id
from public.journal_entries e where e.tenancy_id = tests.id('ten_a1_101') and e.kind = 'charge' and e.period = '2026-03-01';
select tests.authenticate_as('tenant_a');
select lives_ok(format($$ select public.submit_my_claim(%L, 'bkash', 100, 'MINE-1', null) $$, tests.id('bill_own')),
  'the tenant of the bill submits a claim');
select throws_ok(format($$ select public.submit_my_claim(%L, 'bkash', 100, 'MINE-1', null) $$, tests.id('bill_r')),
  'P0002', 'not_found', 'a tenant cannot claim on a neighbour''s bill');
select throws_ok(format($$ select public.submit_my_claim(%L, 'bkash', 100, 'MINE-2', null) $$, tests.id('bill_own')),
  '23505', 'claim_pending', 'the same one-at-a-time rule applies');
select tests.authenticate_as('owner_a');
select throws_ok(format($$ select public.submit_my_claim(%L, 'bkash', 100, 'MINE-3', null) $$, tests.id('bill_own')),
  'P0002', 'not_found', 'an owner is not the tenant, so it is not_found');
select throws_ok($$ select public.submit_my_claim(null, 'bkash', 100, 'MINE-3', null) $$,
  'P0002', 'not_found', 'a null bill is not_found');
select tests.authenticate_as('tenant_a');
select is((select count(*)::int from public.payment_claims where trx_norm = 'MINE-1'), 1, 'and the claim is stored');

-- Who can read claims
select tests.authenticate_as('tenant_a');
select is((select count(*)::int from public.payment_claims where tenancy_id <> tests.id('ten_a1_101')), 0,
  'a tenant sees no claim of another tenancy');
select tests.authenticate_as('owner_b');
select is((select count(*)::int from public.payment_claims where org_id = tests.id('org_a')), 0,
  'another organization''s owner sees none of org A''s claims');

select * from finish();
rollback;

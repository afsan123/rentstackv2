-- The owner decides a claim: confirm posts the payment once and issues the
-- receipt; reject needs a reason; record_cash is idempotent and a caretaker's
-- entry waits for the owner.
begin;
select plan(37);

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
  ('b', private.new_bill_link(tests.id('org_b'), tests.id('bill_b')));
create temp table ids (k text primary key, id uuid) on commit drop;
grant select, insert on ids to anon, authenticated;

-- Three claims from the bill pages: f (500,000), r (400,000), b (100,000).
select tests.authenticate_as_anon();
insert into ids select 'cf', public.submit_payment_claim((select token from tok where k = 'f'), 'bkash', 500000, 'TRX-F', null);
insert into ids select 'cr', public.submit_payment_claim((select token from tok where k = 'r'), 'nagad', 400000, 'TRX-R', null);
insert into ids select 'cb', public.submit_payment_claim((select token from tok where k = 'b'), 'bkash', 100000, 'TRX-B', null);

-- Who may not decide
select is(has_function_privilege('anon', 'public.confirm_claim(uuid)', 'execute'), false, 'anon cannot execute confirm_claim');
select is(has_function_privilege('anon', 'public.reject_claim(uuid, text)', 'execute'), false, 'nor reject_claim');
select is(has_function_privilege('anon', 'public.record_cash(uuid, bigint, text, uuid)', 'execute'), false, 'nor record_cash');
select tests.authenticate_as('staff_a1');
select throws_ok(format($$ select public.confirm_claim(%L) $$, (select id from ids where k = 'cr')),
  '42501', 'not allowed', 'a caretaker cannot confirm');
select throws_ok(format($$ select public.reject_claim(%L, 'no') $$, (select id from ids where k = 'cr')),
  '42501', 'not allowed', 'nor reject');
select tests.authenticate_as('tenant_a');
select throws_ok(format($$ select public.confirm_claim(%L) $$, (select id from ids where k = 'cf')),
  '42501', 'not allowed', 'a tenant cannot confirm');
select tests.authenticate_as('owner_b');
select throws_ok(format($$ select public.confirm_claim(%L) $$, (select id from ids where k = 'cf')),
  '42501', 'not allowed', 'another organization''s owner cannot confirm');
select throws_ok(format($$ select public.confirm_claim(%L) $$, tests.id('none')),
  '42501', 'not allowed', 'an unknown claim looks the same');

-- Confirm
select tests.authenticate_as('owner_a');
insert into ids select 'rf', public.confirm_claim((select id from ids where k = 'cf'));
select tests.clear_authentication();
select is((select state from public.payment_claims where id = (select id from ids where k = 'cf')),
  'confirmed', 'confirming marks the claim confirmed');
select is((select decided_by from public.payment_claims where id = (select id from ids where k = 'cf')),
  tests.uid('owner_a'), 'by the owner');
select is((select count(*)::int from public.journal_entries
  where kind = 'payment' and ref = 'claim:' || (select id from ids where k = 'cf')::text), 1,
  'one payment entry, referenced to the claim');
select is((select owed from public.bill_summaries where bill_id = tests.id('bill_f')), 1550000::bigint,
  'the bill owes 5,000 taka less');
select is((select number from public.receipts where id = (select id from ids where k = 'rf')),
  'R-000001', 'the first receipt of the organization is R-000001');
select is((select amount || '/' || channel || '/' || trx_id from public.receipts where id = (select id from ids where k = 'rf')),
  '500000/bkash/TRX-F', 'it carries amount, channel and TrxID');

-- Confirming again changes nothing
select tests.authenticate_as('owner_a');
select is(public.confirm_claim((select id from ids where k = 'cf')), (select id from ids where k = 'rf'),
  'confirming twice returns the same receipt');
select tests.clear_authentication();
select is((select count(*)::int from public.journal_entries where kind = 'payment'), 1,
  'and posts no second payment');
select is((select count(*)::int from public.receipts where org_id = tests.id('org_a')), 1, 'nor a second receipt');

-- A manager can confirm; numbers go on without a gap; another organization counts alone
select tests.authenticate_as('manager_a');
insert into ids select 'rr', public.confirm_claim((select id from ids where k = 'cr'));
select tests.authenticate_as('owner_b');
insert into ids select 'rb', public.confirm_claim((select id from ids where k = 'cb'));
select tests.clear_authentication();
select is((select number from public.receipts where id = (select id from ids where k = 'rr')), 'R-000002',
  'a manager confirms; the next number is R-000002');
select is((select number from public.receipts where id = (select id from ids where k = 'rb')), 'R-000001',
  'org B starts at R-000001');

-- Reject
select tests.authenticate_as_anon();
insert into ids select 'cf2', public.submit_payment_claim((select token from tok where k = 'f'), 'bkash', 100000, 'TRX-F2', null);
select tests.authenticate_as('owner_a');
select throws_ok(format($$ select public.reject_claim(%L, '   ') $$, (select id from ids where k = 'cf2')),
  '22023', 'a reason is required', 'a rejection needs a reason');
select lives_ok(format($$ select public.reject_claim(%L, 'No such payment') $$, (select id from ids where k = 'cf2')),
  'the owner rejects with a reason');
select is((select state || '/' || reject_reason from public.payment_claims where id = (select id from ids where k = 'cf2')),
  'rejected/No such payment', 'the claim is rejected with the reason');
select throws_ok(format($$ select public.confirm_claim(%L) $$, (select id from ids where k = 'cf2')),
  '22023', 'claim_rejected', 'a rejected claim cannot be confirmed');
select throws_ok(format($$ select public.reject_claim(%L, 'again') $$, (select id from ids where k = 'cf')),
  '22023', 'claim_decided', 'a confirmed claim cannot be rejected');
select tests.clear_authentication();
select is((select count(*)::int from public.receipts where claim_id = (select id from ids where k = 'cf2')), 0,
  'a rejected claim has no receipt');

-- record_cash
select tests.authenticate_as('owner_a');
insert into ids select 'k1', public.record_cash(tests.id('bill_r'), 300000, 'Owner', gen_random_uuid());
select tests.clear_authentication();
select is((select state from public.payment_claims where id = (select id from ids where k = 'k1')),
  'confirmed', 'an owner''s cash entry is confirmed at once');
select is((select count(*)::int from public.receipts where claim_id = (select id from ids where k = 'k1')), 1,
  'and has its receipt');

select tests.authenticate_as('owner_a');
create temp table idem (k uuid) on commit drop;
grant all on idem to authenticated;
insert into idem values ('00000000-0000-4000-8000-0000000000aa');
insert into ids select 'k2', public.record_cash(tests.id('bill_r'), 100000, 'Owner', (select k from idem));
insert into ids select 'k2b', public.record_cash(tests.id('bill_r'), 100000, 'Owner', (select k from idem));
select tests.clear_authentication();
select is((select id from ids where k = 'k2'), (select id from ids where k = 'k2b'),
  'the same key returns the same claim');
select is((select count(*)::int from public.payment_claims where idem_key = (select k from idem)), 1,
  'one claim, however many retries');
select is((select count(*)::int from public.journal_entries where ref = 'claim:' || (select id from ids where k = 'k2')::text), 1,
  'one payment, however many retries');

-- A caretaker records cash for their own building; it waits for the owner
select tests.authenticate_as('staff_a1');
insert into ids select 'k3', public.record_cash(tests.id('bill_r'), 50000, 'Karim', gen_random_uuid());
select throws_ok(format($$ select public.record_cash(%L, 1, 'Karim', gen_random_uuid()) $$, tests.id('bill_f')),
  '42501', 'not allowed', 'but not for a building outside their scope');
select tests.clear_authentication();
select is((select state from public.payment_claims where id = (select id from ids where k = 'k3')),
  'submitted', 'a caretaker''s entry is submitted, not confirmed');
select is((select count(*)::int from public.receipts where claim_id = (select id from ids where k = 'k3')), 0,
  'it has no receipt before the owner confirms');
select tests.authenticate_as('owner_a');
select lives_ok(format($$ select public.confirm_claim(%L) $$, (select id from ids where k = 'k3')),
  'the owner confirms it');
select throws_ok($$ select public.record_cash(null, 1, 'x', gen_random_uuid()) $$,
  '42501', 'not allowed', 'no bill: not allowed');

-- Overpaying in cash becomes an advance, not an error
insert into ids select 'k4', public.record_cash(tests.id('bill_r'), 5000000, 'Owner', gen_random_uuid());
select tests.clear_authentication();
select ok((select advance from public.tenancy_balances where tenancy_id = tests.id('ten_r')) > 0,
  'an owner-recorded overpayment is held as an advance');
select tests.authenticate_as('tenant_a');
select throws_ok(format($$ select public.record_cash(%L, 1, 'x', gen_random_uuid()) $$, tests.id('bill_r')),
  '42501', 'not allowed', 'a tenant cannot record cash');

select * from finish();
rollback;

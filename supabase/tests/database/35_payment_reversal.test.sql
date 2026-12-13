-- Reversing a wrong payment: a new entry, owner only, once, with a reason;
-- the tenant owes the money again and the receipt is void.
begin;
select plan(19);

select tests.seed_two_orgs();
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_r'), tests.id('org_a'), tests.id('unit_a1_102'), 'Rent only', 1000000, '2026-01-01');
select tests.authenticate_as('owner_a');
select public.post_charges(tests.id('ten_r'), '2026-03-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_r'), e.org_id, e.tenancy_id, '2026-03-01', '2026-03-10', e.id
from public.journal_entries e where e.tenancy_id = tests.id('ten_r') and e.kind = 'charge';
create temp table tok (k text primary key, token text) on commit drop;
grant select on tok to anon;
insert into tok values ('r', private.new_bill_link(tests.id('org_a'), tests.id('bill_r')));
create temp table ids (k text primary key, id uuid) on commit drop;
grant select, insert on ids to anon, authenticated;

-- A confirmed claim of 4,000 and a payment entry
select tests.authenticate_as_anon();
insert into ids select 'c', public.submit_payment_claim((select token from tok where k = 'r'), 'bkash', 400000, 'REV-1', null);
select tests.authenticate_as('owner_a');
select public.confirm_claim((select id from ids where k = 'c'));
select tests.clear_authentication();
insert into ids select 'pay', id from public.journal_entries where kind = 'payment' and tenancy_id = tests.id('ten_r');
select is((select owed from public.bill_summaries where bill_id = tests.id('bill_r')), 600000::bigint, 'before: 6,000 owed');

-- Who may reverse
select tests.authenticate_as('manager_a');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, 'oops') $$, tests.id('ten_r'), (select id from ids where k = 'pay')),
  '42501', 'not allowed', 'a manager cannot reverse a payment');
select tests.authenticate_as('staff_a1');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, 'oops') $$, tests.id('ten_r'), (select id from ids where k = 'pay')),
  '42501', 'not allowed', 'nor a caretaker');
select tests.authenticate_as('owner_b');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, 'oops') $$, tests.id('ten_r'), (select id from ids where k = 'pay')),
  '42501', 'not allowed', 'nor another organization''s owner');
select is(has_function_privilege('anon', 'public.post_payment_reversal(uuid, uuid, text)', 'execute'), false, 'anon cannot execute it');

select tests.authenticate_as('owner_a');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, ' ') $$, tests.id('ten_r'), (select id from ids where k = 'pay')),
  '22023', 'a reason is required', 'a reason is required');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, 'x') $$, tests.id('ten_r'),
  (select entry_id from public.journal_lines where account = 'income_rent' and org_id = tests.id('org_a') limit 1)),
  '22023', 'not a payment of this tenancy', 'only a payment can be reversed');
select throws_ok(format($$ select public.post_payment_reversal(%L, %L, 'x') $$, tests.id('ten_r'), tests.id('none')),
  '22023', 'not a payment of this tenancy', 'an unknown entry is refused');

-- The reversal
insert into ids select 'rev', public.post_payment_reversal(tests.id('ten_r'), (select id from ids where k = 'pay'), 'Wrong tenant');
select tests.clear_authentication();
select is((select kind from public.journal_entries where id = (select id from ids where k = 'rev')),
  'payment_reversal', 'a new entry of kind payment_reversal');
select is((select owed from public.bill_summaries where bill_id = tests.id('bill_r')), 1000000::bigint,
  'the tenant owes the full 10,000 again');
select is((select owed from public.tenancy_balances where tenancy_id = tests.id('ten_r')), 1000000::bigint,
  'and the balance agrees');
select is((select sum(amount) from public.journal_lines l join public.journal_entries e on e.id = l.entry_id
  where e.tenancy_id = tests.id('ten_r') and l.account = 'received'), 0::numeric, 'money received nets to zero');
select is((select count(*)::int from public.journal_entries where id = (select id from ids where k = 'pay')), 1,
  'the original payment is still in the books');
select is((select voided_at is not null from public.receipts where claim_id = (select id from ids where k = 'c')),
  true, 'the receipt is void');
select is((select void_reason from public.receipts where claim_id = (select id from ids where k = 'c')),
  'Wrong tenant', 'with the reason');

-- Once only
select tests.authenticate_as('owner_a');
select is(public.post_payment_reversal(tests.id('ten_r'), (select id from ids where k = 'pay'), 'again'),
  (select id from ids where k = 'rev'), 'reversing twice returns the same entry');
select tests.clear_authentication();
select is((select count(*)::int from public.journal_entries where kind = 'payment_reversal'), 1, 'one reversal entry');

-- A payment that was moved to advance is reversed in full too
select tests.authenticate_as('owner_a');
insert into ids select 'big', public.post_payment(tests.id('ten_r'), 1500000, 'big-1', current_date);
select public.post_payment_reversal(tests.id('ten_r'), (select id from ids where k = 'big'), 'Bounced');
select tests.clear_authentication();
select is((select owed from public.tenancy_balances where tenancy_id = tests.id('ten_r')), 1000000::bigint,
  'reversing an overpayment restores what was owed, with no advance left');
select is((select advance from public.tenancy_balances where tenancy_id = tests.id('ten_r')), 0::bigint,
  'and no advance remains');

select * from finish();
rollback;

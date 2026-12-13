-- Bills sit on top of the ledger. Who reads them, that nothing writes them
-- except functions, the owner-only payment channels, and the bill summary
-- (total, paid, owed) derived from the ledger with oldest-first allocation.
begin;
select plan(34);

select tests.seed_two_orgs();
-- A second tenancy in A (not tenant_a's) with a seeded charge for 2026-01.
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_x'), tests.id('org_a'), tests.id('unit_a1_102'), 'Other', 1000000, '2026-01-01');
select tests.post_seed_charge(tests.id('ten_x'), tests.id('org_a'), 1000000);
-- A tenancy for the allocation tests: 2,050,000 a month.
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, service_charge, started_on)
values (tests.id('ten_f'), tests.id('org_a'), tests.id('unit_a2_101'), 'Fifo', 1850000, 200000, '2026-03-01');

-- Bills for the seeded charges, as the billing run will make them.
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_' || t.k), t.org, t.ten, '2026-01-01', '2026-01-10', e.id
from (values ('a', tests.id('org_a'), tests.id('ten_a1_101')),
             ('x', tests.id('org_a'), tests.id('ten_x')),
             ('b', tests.id('org_b'), tests.id('ten_b1_101'))) as t(k, org, ten)
join public.journal_entries e on e.tenancy_id = t.ten and e.kind = 'charge';
insert into public.bill_links (org_id, bill_id, token_hash, expires_at)
values (tests.id('org_a'), tests.id('bill_a'), '\x01'::bytea, now() + interval '1 day');
insert into public.sms_outbox (org_id, bill_id, to_phone)
values (tests.id('org_a'), tests.id('bill_a'), '+8801712345678');
insert into public.payment_channels (org_id, channel, account)
values (tests.id('org_a'), 'bkash', '01711111111');

-- Reading bills
select tests.authenticate_as('owner_a');
select is((select count(*)::int from public.bills), 2, 'an owner reads their organization''s bills');
select tests.authenticate_as('manager_a');
select is((select count(*)::int from public.bills), 2, 'so does a manager');
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.bills), 0, 'a caretaker reads none');
select is((select count(*)::int from public.bill_summaries), 0, 'nor summaries');
select tests.authenticate_as('tenant_a');
select is((select array_agg(id) from public.bills), array[tests.id('bill_a')],
  'a tenant reads only the bill of their own tenancy');
select is((select count(*)::int from public.bill_summaries), 1, 'and its summary');
select tests.authenticate_as('owner_b');
select is((select count(*)::int from public.bills where org_id = tests.id('org_a')), 0,
  'another organization reads none of A''s');
select is((select count(*)::int from public.bills), 1, 'only its own');

-- Links, outbox: readable by nobody
select tests.authenticate_as('owner_a');
select is(tests.as_try('owner_a', 'select 1 from public.bill_links'), 'deny', 'an owner cannot read bill links');
select is(tests.as_try('owner_a', 'select 1 from public.sms_outbox'), 'deny', 'nor the sms outbox');
select is(tests.as_try('staff_a1', 'select 1 from public.bill_links'), 'deny', 'a caretaker cannot read bill links');
select is(tests.as_try('staff_a1', 'select 1 from public.sms_outbox'), 'deny', 'nor the sms outbox');
select is(tests.as_try('tenant_a', 'select 1 from public.bill_links'), 'deny', 'a tenant cannot read bill links');

-- Nobody writes directly
select is(tests.as_try('owner_a', format(
  $$ insert into public.bills (org_id, tenancy_id, period, due_date) values (%L, %L, '2026-02-01', '2026-02-10') $$,
  tests.id('org_a'), tests.id('ten_a1_101'))), 'deny', 'an owner cannot insert a bill');
select is(tests.as_try('owner_a', $$ update public.bills set sent_at = now() $$), 'deny',
  'nor update one');
select is(tests.as_try('owner_a', $$ insert into public.bill_links (org_id, bill_id, token_hash, expires_at)
  select org_id, id, '\x02'::bytea, now() from public.bills $$), 'deny', 'nor insert a link');
select is(tests.as_try('owner_a', $$ update public.bill_links set revoked_at = now() $$), 'deny',
  'nor update a link');
select is(tests.as_try('owner_a', $$ insert into public.sms_outbox (org_id, bill_id, to_phone)
  select org_id, id, '1' from public.bills $$), 'deny', 'nor queue an sms');
select is(tests.as_try('owner_a', $$ update public.sms_outbox set attempts = 9 $$), 'deny',
  'nor update the outbox');
select is(tests.as_try('owner_a', $$ delete from public.bills $$), 'deny', 'nor delete a bill');

-- Payment channels
select tests.authenticate_as('owner_a');
create temp table ch on commit drop as
  select public.save_payment_channel(tests.id('org_a'), 'nagad', '01722222222') as id;
grant select on ch to authenticated;
select isnt((select id from ch), null, 'an owner saves a payment channel');
select is(public.save_payment_channel(tests.id('org_a'), 'nagad', '01733333333'), (select id from ch),
  'saving the same channel again returns the same row');
select is((select account from public.payment_channels where channel = 'nagad'), '01733333333',
  'and updates the account');
select is((select count(*)::int from public.payment_channels where channel = 'nagad'), 1, 'without a second row');
select throws_ok($$ select public.save_payment_channel(tests.id('org_a'), 'paypal', '1') $$,
  '23514', null, 'an unknown channel is refused');
select throws_ok($$ select public.save_payment_channel(tests.id('org_a'), 'rocket', '  ') $$,
  '22023', null, 'an empty account is refused');
select tests.authenticate_as('manager_a');
select throws_ok($$ select public.save_payment_channel(tests.id('org_a'), 'bank', '123') $$,
  '42501', null, 'a manager cannot save a payment channel');
select throws_ok($$ select public.save_payment_channel(null, 'bank', '123') $$,
  '42501', null, 'no organization is refused');
select tests.authenticate_as('owner_b');
select throws_ok($$ select public.save_payment_channel(tests.id('org_a'), 'bank', '123') $$,
  '42501', null, 'another organization''s owner cannot');
select tests.authenticate_as_anon();
select throws_ok($$ select public.save_payment_channel(tests.id('org_a'), 'bank', '123') $$,
  '42501', null, 'anon cannot');

-- Summaries come from the ledger, oldest bill paid first.
select tests.authenticate_as('owner_a');
select count(public.post_charges(tests.id('ten_f'), m::date))
from unnest(array['2026-03-01', '2026-04-01', '2026-05-01']) as m;
select count(public.post_adjustment(tests.id('ten_f'), '2026-04-01', 'Repair', 100000));
select count(public.post_payment(tests.id('ten_f'), 3000000, 'f-1'));
select tests.clear_authentication();
insert into public.bills (org_id, tenancy_id, period, due_date, charge_entry_id)
select e.org_id, e.tenancy_id, e.period, e.period + 9, e.id
from public.journal_entries e where e.tenancy_id = tests.id('ten_f') and e.kind = 'charge';
select tests.authenticate_as('owner_a');
select results_eq(
  $$ select period::text, total, paid, owed from public.bill_summaries
     where tenancy_id = tests.id('ten_f') order by period $$,
  $$ values ('2026-03-01', 2050000::bigint, 2050000::bigint, 0::bigint),
            ('2026-04-01', 2150000::bigint, 950000::bigint, 1200000::bigint),
            ('2026-05-01', 2050000::bigint, 0::bigint, 2050000::bigint) $$,
  'a payment settles the oldest bill first, an adjustment adds to its month');

-- Money paid before billing is held as an advance and applied to the bills as
-- they come; it must be counted once, not once as the payment and again as the
-- applied advance.
insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy)
values (tests.id('unit_g'), tests.id('org_a'), tests.id('prop_a1'), '201', 2, 0, 'occupied'),
       (tests.id('unit_h'), tests.id('org_a'), tests.id('prop_a1'), '202', 2, 0, 'occupied');
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_g'), tests.id('org_a'), tests.id('unit_g'), 'Advance One', 1000000, '2026-01-01'),
       (tests.id('ten_h'), tests.id('org_a'), tests.id('unit_h'), 'Advance Two', 1000000, '2026-01-01');
select count(public.post_payment(tests.id('ten_g'), 1000000, 'g-1'));
select count(public.post_charges(tests.id('ten_g'), m::date))
from unnest(array['2026-01-01', '2026-02-01']) as m;
select count(public.post_payment(tests.id('ten_h'), 2500000, 'h-1'));
select count(public.post_charges(tests.id('ten_h'), m::date))
from unnest(array['2026-01-01', '2026-02-01', '2026-03-01']) as m;
select tests.clear_authentication();
insert into public.bills (org_id, tenancy_id, period, due_date, charge_entry_id)
select e.org_id, e.tenancy_id, e.period, e.period + 9, e.id
from public.journal_entries e
where e.tenancy_id in (tests.id('ten_g'), tests.id('ten_h')) and e.kind = 'charge';
select tests.authenticate_as('owner_a');
select results_eq(
  $$ select period::text, total, paid, owed from public.bill_summaries
     where tenancy_id = tests.id('ten_g') order by period $$,
  $$ values ('2026-01-01', 1000000::bigint, 1000000::bigint, 0::bigint),
            ('2026-02-01', 1000000::bigint, 0::bigint, 1000000::bigint) $$,
  'a payment made before billing settles only the first bill');
select is((select sum(owed)::bigint from public.bill_summaries where tenancy_id = tests.id('ten_g')),
  (select owed from public.tenancy_balances where tenancy_id = tests.id('ten_g')),
  'and the bills'' owed matches the tenancy balance');
select results_eq(
  $$ select period::text, paid, owed from public.bill_summaries
     where tenancy_id = tests.id('ten_h') order by period $$,
  $$ values ('2026-01-01', 1000000::bigint, 0::bigint),
            ('2026-02-01', 1000000::bigint, 0::bigint),
            ('2026-03-01', 500000::bigint, 500000::bigint) $$,
  'an advance applied across several bills is counted once');

select * from finish();
rollback;

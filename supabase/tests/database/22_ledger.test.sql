-- The ledger: every entry balances, postings are safe to repeat, an overpayment
-- becomes an advance and is used by the next charge, and only owners and
-- managers can post. These mirror the money rules in the demo store.
begin;
select plan(51);

select tests.seed_two_orgs();
-- A tenancy of its own, so the seeded charge on A1-101 stays out of the sums.
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, service_charge, started_on)
values (tests.id('ten_l'), tests.id('org_a'), tests.id('unit_a1_102'), 'Ledger', 1850000, 200000, '2026-03-01');
create temp table ids on commit drop as select tests.id('ten_l') as t;
grant select on ids to authenticated;

select tests.authenticate_as('owner_a');

-- Charging
create temp table march on commit drop as
  select public.post_charges((select t from ids), '2026-03-01') as id;
grant select on march to authenticated;
select isnt((select id from march), null, 'an owner charges a month');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  2050000::bigint, 'rent plus service charge is owed');
select is((select count(*)::int from public.journal_lines where entry_id = (select id from march)),
  3, 'receivable, rent income and service income');
select is(public.post_charges((select t from ids), '2026-03-01'), (select id from march),
  'charging the same month again returns the same entry');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  2050000::bigint, 'and owes nothing more');
select throws_ok($$ select public.post_charges((select t from ids), '2026-03-15') $$,
  '22023', null, 'a period must be the first of a month');
select throws_ok($$ select public.post_charges(null, '2026-03-01') $$,
  '42501', null, 'no tenancy is refused');

-- Paying
select lives_ok($$ select public.post_payment((select t from ids), 1000000, 'claim-1') $$,
  'a part payment posts');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  1050000::bigint, 'it reduces what is owed');
select is(public.post_payment((select t from ids), 1000000, 'claim-1'),
  (select id from public.journal_entries where ref = 'claim-1'),
  'posting the same reference again returns the same entry');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  1050000::bigint, 'and does not count twice');
select lives_ok($$ select public.post_payment((select t from ids), 1050000, 'claim-2') $$, 'the rest is paid');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  0::bigint, 'nothing is owed');
select throws_ok($$ select public.post_payment((select t from ids), 0, 'claim-x') $$,
  '22023', null, 'a payment must be positive');
select throws_ok($$ select public.post_payment((select t from ids), 100, null) $$,
  '22023', null, 'a payment needs a reference');
select throws_ok($$ select public.post_payment(tests.id('ten_a1_101'), 100, 'claim-1') $$,
  '23505', null, 'a reference cannot be reused on another tenancy');

-- Overpaying: the extra is held as an advance
select lives_ok($$ select public.post_payment((select t from ids), 500000, 'claim-3') $$, 'an overpayment posts');
select is((select advance from public.tenancy_balances where tenancy_id = (select t from ids)),
  500000::bigint, 'the extra is held as an advance');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  0::bigint, 'and nothing is owed');

-- The next charge uses the advance
select lives_ok($$ select public.post_charges((select t from ids), '2026-04-01') $$, 'the next month is charged');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  1550000::bigint, 'the advance is applied to it');
select is((select advance from public.tenancy_balances where tenancy_id = (select t from ids)),
  0::bigint, 'and is used up');

-- Adjustments
select lives_ok($$ select public.post_payment((select t from ids), 1550000, 'claim-4') $$, 'April is paid');
select lives_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'Discount', -300000) $$,
  'a discount after payment posts');
select is((select advance from public.tenancy_balances where tenancy_id = (select t from ids)),
  300000::bigint, 'the paid extra is held, not lost');
select lives_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'Repair', 100000) $$,
  'an extra charge posts');
select is((select owed from public.tenancy_balances where tenancy_id = (select t from ids)),
  0::bigint, 'it is covered by the advance');
select is((select advance from public.tenancy_balances where tenancy_id = (select t from ids)),
  200000::bigint, 'leaving the rest');
select throws_ok($$ select public.post_adjustment((select t from ids), '2026-09-01', 'Late', 100) $$,
  '22023', null, 'a month with no charge cannot be adjusted');
select throws_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'None', 0) $$,
  '22023', null, 'a zero adjustment is refused');
select throws_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', '  ', 100) $$,
  '22023', null, 'an adjustment needs a reason');

-- A discount cannot take a month below nothing (April is 2,050,000 charged,
-- -300,000 and +100,000 adjusted: 1,850,000 now)
select throws_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'Too much', -1850001) $$,
  '22023', null, 'a discount of one poisha more than the month totals is refused');
select lives_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'All of it', -1850000) $$,
  'a discount equal to what the month totals is allowed');
select throws_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'Once more', -1) $$,
  '22023', null, 'and not a poisha below it');
select lives_ok($$ select public.post_adjustment((select t from ids), '2026-04-01', 'Back up', 500) $$,
  'a positive adjustment is still fine');

-- Who may post
select tests.authenticate_as('manager_a');
select lives_ok($$ select public.post_charges((select t from ids), '2026-05-01') $$, 'a manager posts');
select tests.authenticate_as('staff_a1');
select throws_ok($$ select public.post_payment((select t from ids), 100, 'staff-cash') $$,
  '42501', null, 'a caretaker cannot post a payment: cash waits for the owner');
select throws_ok($$ select public.post_charges((select t from ids), '2026-06-01') $$,
  '42501', null, 'nor a charge');
select tests.authenticate_as('tenant_a');
select throws_ok($$ select public.post_payment((select t from ids), 100, 'tenant') $$,
  '42501', null, 'a tenant cannot post');
select tests.authenticate_as('owner_b');
select throws_ok($$ select public.post_charges((select t from ids), '2026-06-01') $$,
  '42501', null, 'another organization''s owner cannot post');
select tests.authenticate_as_anon();
select throws_ok($$ select public.post_charges((select t from ids), '2026-06-01') $$,
  '42501', null, 'anon cannot post');

-- Who may read
select tests.authenticate_as('tenant_a');
select is((select owed from public.tenancy_balances where tenancy_id = tests.id('ten_a1_101')),
  1850000::bigint, 'a tenant reads their own balance');
select is((select count(*)::int from public.journal_entries where tenancy_id = (select t from ids)),
  0, 'but not another tenancy''s entries');
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.journal_entries), 0, 'a caretaker reads no ledger');
select tests.authenticate_as('owner_b');
select is((select count(*)::int from public.journal_entries where org_id = tests.id('org_a')),
  0, 'another organization reads none');

-- The books cannot be changed
select tests.authenticate_as('owner_a');
select is(tests.as_try('owner_a', $$ update public.journal_lines set amount = 1 $$), 'deny',
  'an owner cannot edit a line');
select tests.clear_authentication();
select throws_ok($$ update public.journal_entries set memo = 'x' $$, '42501', null,
  'even the superuser cannot edit an entry');
select throws_ok($$ delete from public.journal_lines $$, '42501', null,
  'or delete a line');
select throws_ok($$ delete from public.tenancies where id = tests.id('ten_l') $$, '23503', null,
  'a tenancy with entries cannot be deleted');
select throws_ok($$
  do $d$ declare v uuid := gen_random_uuid(); begin
    insert into public.journal_entries (id, org_id, tenancy_id, kind)
      values (v, tests.id('org_a'), tests.id('ten_l'), 'charge');
    insert into public.journal_lines (entry_id, org_id, account, amount) values
      (v, tests.id('org_a'), 'receivable', 100), (v, tests.id('org_a'), 'income_rent', -90);
    set constraints all immediate;
  end $d$ $$, '23514', null, 'an entry that does not sum to zero is rejected');

select is_empty(
  $$ select entry_id from public.journal_lines group by entry_id having sum(amount) <> 0 $$,
  'every entry sums to zero');

select * from finish();
rollback;

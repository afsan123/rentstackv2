-- The billing run: one bill, one link and at most one SMS per tenancy and month,
-- safe to repeat; only owners and managers run it; a bill keeps the charge it
-- was posted with; resend and revoke leave exactly the links they should.
begin;
select plan(72);

select tests.seed_two_orgs();
-- A tenant with no phone, and one who moved out before this month.
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, due_day, started_on)
values (tests.id('ten_np'), tests.id('org_a'), tests.id('unit_a1_102'), 'No Phone', null, 1000000, 10, '2026-01-01');
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, started_on, ended_on)
values (tests.id('ten_end'), tests.id('org_a'), tests.id('unit_a2_101'), 'Moved Out', '+8801911111111',
  500000, '2025-06-01', '2026-02-28');

insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy)
values (tests.id('unit_free'), tests.id('org_a'), tests.id('prop_a1'), '103', 1, 0, 'occupied');
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, service_charge, started_on)
values (tests.id('ten_free'), tests.id('org_a'), tests.id('unit_free'), 'Rent Free', '+8801922222222', 0, 0, '2026-01-01');
create temp table per on commit drop as
  select date_trunc('month', current_date)::date as p;
grant select on per to authenticated;

-- Callers who may not
select is(has_function_privilege('anon', 'public.run_billing(uuid, date)', 'execute'), false,
  'anon has no execute on run_billing');
select is(has_function_privilege('authenticated', 'public.run_billing(uuid, date)', 'execute'), true,
  'authenticated can run billing');
select is(has_function_privilege('anon', 'public.resend_bill(uuid)', 'execute'), false,
  'anon has no execute on resend_bill');
select is(has_function_privilege('authenticated', 'public.resend_bill(uuid)', 'execute'), true,
  'authenticated can resend');
select is((select count(*)::int from pg_proc p join pg_namespace n on n.oid = p.pronamespace
  where n.nspname = 'public' and p.proname in ('run_billing', 'resend_bill')
    and 'p_base_url' = any (p.proargnames)), 0,
  'no caller can choose the link''s base address');
select is(has_function_privilege('authenticated', 'private.new_bill_link(uuid, uuid)', 'execute'), false,
  'authenticated cannot call new_bill_link');
select tests.authenticate_as('staff_a1');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), (select p from per)) $$,
  '42501', null, 'a caretaker cannot run billing');
select throws_ok($$ select * from public.run_billing(tests.id('no_such_org'), (select p from per)) $$,
  '42501', null, 'a caretaker is refused even for an organization with nothing to bill');
select tests.authenticate_as('tenant_a');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), (select p from per)) $$,
  '42501', null, 'a tenant cannot');
select tests.authenticate_as('owner_b');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), (select p from per)) $$,
  '42501', null, 'another organization''s owner cannot');
select tests.authenticate_as('nobody');
select throws_ok($$ select * from public.run_billing(null, (select p from per)) $$,
  '42501', null, 'no organization is refused');
select tests.authenticate_as_anon();
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), (select p from per)) $$,
  '42501', null, 'anon cannot');
-- Period bounds
select tests.authenticate_as('owner_a');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), (select p + 14 from per)) $$,
  '22023', null, 'a period must be the first of a month');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'), null) $$,
  '22023', null, 'a period is required');
select throws_ok($$ select * from public.run_billing(tests.id('org_a'),
  ((select p from per) + interval '2 months')::date) $$,
  '22023', null, 'a month beyond next month is refused');

-- The run
create temp table run1 on commit drop as
  select * from public.run_billing(tests.id('org_a'), (select p from per));
grant select on run1 to authenticated;
select is((select count(*)::int from run1), 2, 'two tenancies are billed; the one that moved out is not');
select is((select count(*)::int from run1 where queued), 1, 'one SMS is queued');
select is((select queued from run1 where tenancy_id = tests.id('ten_np')), false,
  'the tenant without a phone is billed but nothing is queued');
select is((select count(*)::int from run1 where bill_id is null), 0, 'every row has a bill');
select is((select count(*)::int from public.bills where period = (select p from per)), 2,
  'two bills exist for the month');
select is((select count(*)::int from public.bills where tenancy_id = tests.id('ten_end')), 0,
  'a tenancy that ended before the month has no bill');
select is((select due_date from public.bills where tenancy_id = tests.id('ten_a1_101') and period = (select p from per)),
  ((select p from per) + interval '1 month')::date + 4, 'due the month after, on the due day (5th)');
select is((select due_date from public.bills where tenancy_id = tests.id('ten_np') and period = (select p from per)),
  ((select p from per) + interval '1 month')::date + 9, 'a tenancy''s own due day (10th) is used');
select is((select count(*)::int from public.bills b join public.journal_entries e on e.id = b.charge_entry_id
  where b.period = (select p from per) and e.kind = 'charge' and e.period = b.period and e.tenancy_id = b.tenancy_id),
  2, 'each bill points at its charge entry');

select tests.clear_authentication();
select is((select count(*)::int from public.bill_links where bill_id in (select bill_id from run1)), 2,
  'one link per bill');
select is((select count(*)::int from public.sms_outbox where bill_id in (select bill_id from run1)), 1,
  'one outbox row');
select is((select to_phone from public.sms_outbox where bill_id in (select bill_id from run1)),
  '+8801712345678', 'sent to the tenancy''s phone');
select matches((select body from public.sms_outbox where bill_id in (select bill_id from run1)),
  'আপনার .* মাসের ভাড়ার বিল', 'the body is Bangla');
select matches((select body from public.sms_outbox where bill_id in (select bill_id from run1)),
  'https://rentstack\.example/b/[0-9a-f]{64}$', 'and ends with the link');
select is((select l.token_hash from public.bill_links l where l.bill_id = (select bill_id from run1 where queued)),
  extensions.digest((select substring(body from '[0-9a-f]{64}$') from public.sms_outbox
    where bill_id = (select bill_id from run1 where queued)), 'sha256'),
  'only the hash of the link''s token is stored');
select is((select count(*)::int from public.bill_links
  where bill_id in (select bill_id from run1)
    and expires_at between now() + interval '89 days' and now() + interval '91 days'
    and revoked_at is null), 2, 'links last 90 days');

-- Repeating is safe
select tests.authenticate_as('owner_a');
create temp table run2 on commit drop as
  select * from public.run_billing(tests.id('org_a'), (select p from per));
grant select on run2 to authenticated;
select is((select count(*)::int from run2), 2, 'a second run returns the same two tenancies');
select is((select count(*)::int from run2 where queued), 0, 'nothing is queued again');
select is((select array_agg(bill_id order by bill_id) from run2),
  (select array_agg(bill_id order by bill_id) from run1), 'with the same bills');
select tests.clear_authentication();
select is((select count(*)::int from public.bills where period = (select p from per)), 2, 'no extra bill');
select is((select count(*)::int from public.bill_links where bill_id in (select bill_id from run1)), 2, 'no extra link');
select is((select count(*)::int from public.sms_outbox where bill_id in (select bill_id from run1)), 1, 'no extra SMS');

-- A bill keeps the charge it was posted with
update public.tenancies set rent = 9999999 where id = tests.id('ten_a1_101');
select tests.authenticate_as('owner_a');
select count(*) into temp junk from public.run_billing(tests.id('org_a'), (select p from per));
select is((select total from public.bill_summaries where tenancy_id = tests.id('ten_a1_101') and period = (select p from per)),
  1850000::bigint, 'changing the rent afterwards does not change the posted charge');
select is((select count(*)::int from public.journal_entries
  where tenancy_id = tests.id('ten_a1_101') and kind = 'charge' and period = (select p from per)), 1,
  'and posts no second charge');

select is((select count(*)::int from public.bills where tenancy_id = tests.id('ten_free')), 0,
  'a rent-free tenancy is left out, and the run still succeeds for the others');
select is((select count(*)::int from run1 where tenancy_id = tests.id('ten_free')), 0, 'and is not returned');

-- Earlier months, and who is included
select is((select count(*)::int from public.run_billing(tests.id('org_a'), '2026-02-01')), 3,
  'a month before the move-out bills the tenancy that was still there');
select is((select count(*)::int from public.run_billing(tests.id('org_a'), '2026-03-01')), 2,
  'and the month after leaves it out');
select tests.clear_authentication();
select is((select count(*)::int from (
  select entry_id from public.journal_lines group by entry_id having sum(amount) <> 0) x), 0,
  'every ledger entry still sums to zero');

-- Resend
select tests.authenticate_as('manager_a');
create temp table b1 on commit drop as
  select bill_id from run1 where tenancy_id = tests.id('ten_a1_101');
grant select on b1 to authenticated;
select lives_ok($$ select public.resend_bill((select bill_id from b1)) $$, 'a manager resends a bill');
select tests.clear_authentication();
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)), 2,
  'the bill now has two links');
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)
  and revoked_at is null and expires_at > now()), 1, 'exactly one is live');
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)
  and revoked_at is null and expires_at between now() + interval '89 days' and now() + interval '91 days'), 1,
  'and it lasts 90 days');
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from b1)), 2,
  'a second SMS is queued');
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from b1)
  and body is not null), 1, 'only the new one still carries a link');
select results_eq($$ select body is null, last_error from public.sms_outbox
  where bill_id = (select bill_id from b1) and body is null $$,
  $$ values (true, 'superseded'::text) $$, 'the older unsent one is closed as superseded');
select tests.authenticate_as('owner_a');
select public.resend_bill((select bill_id from b1));
select tests.clear_authentication();
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)
  and revoked_at is null and expires_at > now()), 1, 'resending again still leaves exactly one live link');
select tests.authenticate_as('owner_a');
select public.resend_bill((select bill_id from run1 where tenancy_id = tests.id('ten_np')));
select tests.clear_authentication();
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from run1 where tenancy_id = tests.id('ten_np'))), 0,
  'resending to a tenant without a phone queues nothing');
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from run1 where tenancy_id = tests.id('ten_np'))
  and revoked_at is null), 1, 'but still leaves one live link');

-- Revoke
select tests.authenticate_as('owner_a');
select lives_ok($$ select public.revoke_bill_link((select bill_id from b1)) $$, 'an owner revokes a bill''s link');
select tests.clear_authentication();
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)
  and revoked_at is null), 0, 'no live link is left');
select is((select count(*)::int from public.bill_links where bill_id = (select bill_id from b1)), 3,
  'the links are kept');
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from b1)
  and body is not null), 0, 'revoking closes the unsent message too');
select is((select last_error from public.sms_outbox where bill_id = (select bill_id from b1)
  and last_error = 'revoked' limit 1), 'revoked', 'as revoked');

-- A message already sent is left as it is
update public.sms_outbox set sent_at = now(), last_error = null
where id = (select id from public.sms_outbox where bill_id = (select bill_id from b1) order by created_at limit 1);
select tests.authenticate_as('owner_a');
select public.resend_bill((select bill_id from b1));
select tests.clear_authentication();
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from b1)
  and sent_at is not null and last_error is null), 1, 'a sent message keeps no error');
select is((select count(*)::int from public.sms_outbox where bill_id = (select bill_id from b1)
  and body is not null), 1, 'and the fresh resend is the only live one');
select tests.authenticate_as('owner_a');
select public.revoke_bill_link((select bill_id from b1));
select tests.clear_authentication();

-- Who may resend and revoke
select tests.authenticate_as('staff_a1');
select throws_ok($$ select public.resend_bill((select bill_id from b1)) $$, '42501', null, 'a caretaker cannot resend');
select throws_ok($$ select public.revoke_bill_link((select bill_id from b1)) $$, '42501', null, 'nor revoke');
select tests.authenticate_as('tenant_a');
select throws_ok($$ select public.resend_bill((select bill_id from b1)) $$, '42501', null, 'a tenant cannot resend');
select tests.authenticate_as('owner_b');
select throws_ok($$ select public.resend_bill((select bill_id from b1)) $$, '42501', null, 'another organization cannot');
select throws_ok($$ select public.revoke_bill_link((select bill_id from b1)) $$, '42501', null, 'nor revoke');
select throws_ok($$ select public.resend_bill(null) $$, '42501', null, 'no bill is refused');
select throws_ok($$ select public.revoke_bill_link(tests.id('no_such_bill')) $$, '42501', null,
  'an unknown bill is refused');
select tests.authenticate_as_anon();
select throws_ok($$ select public.resend_bill((select bill_id from b1)) $$, '42501', null, 'anon cannot resend');

-- The SMS amount is lakh-grouped
select tests.clear_authentication();
insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy)
values (tests.id('unit_big'), tests.id('org_a'), tests.id('prop_a1'), '104', 1, 0, 'occupied');
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, started_on)
values (tests.id('ten_big'), tests.id('org_a'), tests.id('unit_big'), 'Big', '+8801933333333', 12500000, '2026-01-01');

select tests.authenticate_as('owner_a');
select count(*) into temp junk2 from public.run_billing(tests.id('org_a'), '2026-04-01');
select tests.clear_authentication();
select matches((select o.body from public.sms_outbox o join public.bills b on b.id = o.bill_id
  where b.tenancy_id = tests.id('ten_big') and b.period = '2026-04-01'),
  '৳ 1,25,000।', 'the amount is lakh-grouped');
select is((select count(*)::int from public.sms_outbox o join public.bills b on b.id = o.bill_id
  where b.tenancy_id = tests.id('ten_free')), 0, 'a rent-free tenancy never gets an SMS');

-- Another organization bills its own
select tests.authenticate_as('owner_b');
select is((select count(*)::int from public.run_billing(tests.id('org_b'), (select p from per))), 1,
  'another organization''s owner bills their own tenancy');

select * from finish();
rollback;

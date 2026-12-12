begin;
select plan(11);

select tests.seed_two_orgs();

select tests.authenticate_as('owner_a');
update public.units set default_rent = 1900000 where id = tests.id('unit_a1_101');

select tests.clear_authentication();
select is(
  (select count(*)::int from public.audit_logs
   where table_name = 'units' and action = 'update' and row_id = tests.id('unit_a1_101')),
  1, 'one update leaves one audit row');
select is(
  (select actor from public.audit_logs
   where table_name = 'units' and action = 'update' and row_id = tests.id('unit_a1_101')),
  tests.uid('owner_a'), 'the audit row names who did it');
select is(
  (select (old_row ->> 'default_rent') || '>' || (new_row ->> 'default_rent') from public.audit_logs
   where table_name = 'units' and action = 'update' and row_id = tests.id('unit_a1_101')),
  '1850000>1900000', 'it keeps the old and the new values');

-- Review focus 5: one audit row per changed row, and no user needed.
create temp table before_count on commit drop as
  select count(*)::int as n from public.audit_logs where table_name = 'units' and action = 'update';
update public.units set floor = floor where property_id = tests.id('prop_a1');
select is(
  (select count(*)::int from public.audit_logs where table_name = 'units' and action = 'update')
    - (select n from before_count),
  2, 'a statement touching two rows leaves two audit rows');
select is(
  (select count(*)::int from public.audit_logs
   where table_name = 'units' and action = 'update' and actor is null),
  2, 'a change with no signed-in user is audited with a null actor');

-- Who can read it.
select tests.authenticate_as('owner_a');
select ok((select count(*) from public.audit_logs) > 0, 'owner_a reads org A''s audit rows');
select is((select count(*)::int from public.audit_logs where org_id = tests.id('org_b')), 0,
  'and none of org B''s');
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.audit_logs), 0, 'staff read none');
select tests.authenticate_as('tenant_a');
select is((select count(*)::int from public.audit_logs), 0, 'tenants read none');

-- Append-only, even for an owner.
select tests.authenticate_as('owner_a');
select throws_ok($$ update public.audit_logs set action = 'insert' $$, '42501', null,
  'an owner cannot edit the audit log');
select throws_ok($$ delete from public.audit_logs $$, '42501', null,
  'an owner cannot delete from the audit log');

select * from finish();
rollback;

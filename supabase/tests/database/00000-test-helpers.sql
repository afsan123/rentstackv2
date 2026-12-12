-- Shared helpers for the pgTAP suite. This file is not a test: it installs
-- the `tests` schema once, before the numbered test files run (alphabetical
-- order). It is committed on purpose; each test file rolls its own changes back.

create extension if not exists pgtap with schema extensions;

create schema if not exists tests;
grant usage on schema tests to anon, authenticated;

-- A stable id per persona name, so tests can refer to a user before and
-- after creating them.
create or replace function tests.uid(p_name text) returns uuid
language sql immutable set search_path = '' as $$ select md5('rentstack-test-user:' || p_name)::uuid $$;

create or replace function tests.create_user(p_name text) returns uuid
language plpgsql set search_path = '' as $$
declare v_id uuid := tests.uid(p_name);
begin
  insert into auth.users (id, aud, role, email, raw_app_meta_data, raw_user_meta_data,
                          created_at, updated_at)
  values (v_id, 'authenticated', 'authenticated', p_name || '@test.local',
          '{}'::jsonb, '{}'::jsonb, now(), now())
  on conflict (id) do nothing;
  return v_id;
end $$;

-- Acts as a signed-in user for the rest of the transaction.
create or replace function tests.authenticate_as(p_name text) returns void
language plpgsql set search_path = '' as $$
begin
  perform tests.clear_authentication();
  perform set_config('request.jwt.claims',
    json_build_object('sub', tests.uid(p_name), 'role', 'authenticated')::text, true);
  perform set_config('request.jwt.claim.sub', tests.uid(p_name)::text, true);
  perform set_config('request.jwt.claim.role', 'authenticated', true);
  execute 'set local role authenticated';
end $$;

create or replace function tests.authenticate_as_anon() returns void
language plpgsql set search_path = '' as $$
begin
  perform tests.clear_authentication();
  perform set_config('request.jwt.claims', json_build_object('role', 'anon')::text, true);
  perform set_config('request.jwt.claim.role', 'anon', true);
  execute 'set local role anon';
end $$;

create or replace function tests.clear_authentication() returns void
language plpgsql set search_path = '' as $$
begin
  execute 'reset role';
  perform set_config('request.jwt.claims', '', true);
  perform set_config('request.jwt.claim.sub', '', true);
  perform set_config('request.jwt.claim.role', '', true);
end $$;

grant execute on all functions in schema tests to anon, authenticated;

-- Runs one statement and says whether it did something: 'allow' if it ran
-- and touched at least one row, 'deny' if it errored or touched none. Whatever
-- it did is rolled back, so a probe never changes the test's data.
create or replace function tests.try_sql(p_sql text) returns text
language plpgsql set search_path = '' as $$
declare v_rows bigint;
begin
  begin
    execute p_sql;
    get diagnostics v_rows = row_count;
    raise exception using errcode = 'RS001', message = v_rows::text;
  exception
    when sqlstate 'RS001' then
      return case when sqlerrm::bigint > 0 then 'allow' else 'deny' end;
    when others then
      return 'deny';
  end;
end $$;

-- try_sql as a given persona ('anon' for the anonymous role).
create or replace function tests.as_try(p_persona text, p_sql text) returns text
language plpgsql set search_path = '' as $$
declare v_result text;
begin
  if p_persona = 'anon' then
    perform tests.authenticate_as_anon();
  else
    perform tests.authenticate_as(p_persona);
  end if;
  v_result := tests.try_sql(p_sql);
  perform tests.clear_authentication();
  return v_result;
end $$;
grant execute on function tests.try_sql(text), tests.as_try(text, text) to anon, authenticated;

-- A stable id per fixture label (orgs, properties, units, tenancies).
create or replace function tests.id(p_label text) returns uuid
language sql immutable set search_path = '' as $$ select md5('rentstack-test-id:' || p_label)::uuid $$;

-- Inserts a balanced charge directly (as the superuser), bypassing the posting
-- functions, so tests can read the ledger as each persona.
create or replace function tests.post_seed_charge(p_tenancy uuid, p_org uuid, p_amount bigint)
returns void language plpgsql set search_path = '' as $$
declare v_id uuid := gen_random_uuid();
begin
  insert into public.journal_entries (id, org_id, tenancy_id, kind, period)
  values (v_id, p_org, p_tenancy, 'charge', '2026-01-01');
  insert into public.journal_lines (entry_id, org_id, account, amount) values
    (v_id, p_org, 'receivable', p_amount), (v_id, p_org, 'income_rent', -p_amount);
end $$;


-- Two organizations and the personas every test uses:
--   owner_a, manager_a, staff_a1, staff_a2 (org A); owner_b, staff_b (org B);
--   tenant_a (a tenant, no membership); nobody (signed in, nothing).
-- Run it as the superuser at the start of a test, before authenticate_as().
create or replace function tests.seed_two_orgs() returns void
language plpgsql set search_path = '' as $$
begin
  perform tests.create_user(n) from unnest(array[
    'owner_a', 'manager_a', 'staff_a1', 'staff_a2', 'tenant_a', 'owner_b', 'staff_b', 'nobody'
  ]) as n;

  insert into public.organizations (id, name) values
    (tests.id('org_a'), 'Org A'), (tests.id('org_b'), 'Org B');

  insert into public.memberships (org_id, user_id, role) values
    (tests.id('org_a'), tests.uid('owner_a'), 'owner'),
    (tests.id('org_a'), tests.uid('manager_a'), 'manager'),
    (tests.id('org_a'), tests.uid('staff_a1'), 'staff'),
    (tests.id('org_a'), tests.uid('staff_a2'), 'staff'),
    (tests.id('org_b'), tests.uid('owner_b'), 'owner'),
    (tests.id('org_b'), tests.uid('staff_b'), 'staff');

  insert into public.properties (id, org_id, name, area) values
    (tests.id('prop_a1'), tests.id('org_a'), 'A1', 'Mirpur'),
    (tests.id('prop_a2'), tests.id('org_a'), 'A2', 'Uttara'),
    (tests.id('prop_b1'), tests.id('org_b'), 'B1', 'Dhanmondi'),
    (tests.id('prop_b2'), tests.id('org_b'), 'B2', 'Banani');

  insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy) values
    (tests.id('unit_a1_101'), tests.id('org_a'), tests.id('prop_a1'), '101', 1, 1850000, 'occupied'),
    (tests.id('unit_a1_102'), tests.id('org_a'), tests.id('prop_a1'), '102', 1, 1850000, 'vacant'),
    (tests.id('unit_a2_101'), tests.id('org_a'), tests.id('prop_a2'), '101', 1, 2000000, 'occupied'),
    (tests.id('unit_b1_101'), tests.id('org_b'), tests.id('prop_b1'), '101', 1, 2200000, 'occupied'),
    (tests.id('unit_b1_102'), tests.id('org_b'), tests.id('prop_b1'), '102', 1, 2200000, 'vacant');

  insert into public.member_property_scopes (user_id, org_id, property_id) values
    (tests.uid('staff_a1'), tests.id('org_a'), tests.id('prop_a1')),
    (tests.uid('staff_a2'), tests.id('org_a'), tests.id('prop_a2')),
    (tests.uid('staff_b'), tests.id('org_b'), tests.id('prop_b1'));

  -- tenant_a rents A1-101; org B's tenant has no account.
  insert into public.tenancies
    (id, org_id, unit_id, tenant_user_id, tenant_name, phone, rent, started_on) values
    (tests.id('ten_a1_101'), tests.id('org_a'), tests.id('unit_a1_101'),
     tests.uid('tenant_a'), 'Tenant A', '+8801712345678', 1850000, '2026-01-01'),
    (tests.id('ten_b1_101'), tests.id('org_b'), tests.id('unit_b1_101'),
     null, 'Tenant B', '+8801812345678', 2200000, '2026-01-01');

  -- One pending staff invite in each organization.
  insert into public.invites (id, org_id, role, phone, invited_by) values
    (tests.id('inv_a'), tests.id('org_a'), 'staff', '8801700000001', tests.uid('owner_a')),
    (tests.id('inv_b'), tests.id('org_b'), 'staff', '8801700000002', tests.uid('owner_b'));
  -- A posted charge in each organization, so the ledger has rows to read.
  perform tests.post_seed_charge(tests.id('ten_a1_101'), tests.id('org_a'), 1850000);
  perform tests.post_seed_charge(tests.id('ten_b1_101'), tests.id('org_b'), 2200000);
end $$;
grant execute on function tests.seed_two_orgs() to anon, authenticated;

select plan(1);
select pass('test helpers installed');
select * from finish();

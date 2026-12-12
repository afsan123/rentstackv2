begin;
select plan(24);

select tests.seed_two_orgs();

-- Review focus 1: a child cannot point at a parent from another organization.
select throws_ok(
  format($$ insert into public.units (org_id, property_id, code, floor, default_rent, occupancy)
            values (%L, %L, '999', 1, 1000, 'vacant') $$,
         tests.id('org_a'), tests.id('prop_b1')),
  '23503', null, 'a unit of org A cannot belong to a property of org B');
select throws_ok(
  format($$ insert into public.member_property_scopes (user_id, org_id, property_id)
            values (%L, %L, %L) $$,
         tests.uid('staff_a1'), tests.id('org_a'), tests.id('prop_b1')),
  '23503', null, 'a scope cannot point at another organization''s property');
select throws_ok(
  format($$ insert into public.member_property_scopes (user_id, org_id, property_id)
            values (%L, %L, %L) $$,
         tests.uid('nobody'), tests.id('org_a'), tests.id('prop_a1')),
  '23503', null, 'a scope needs a membership in that organization');

select throws_ok(
  format($$ insert into public.units (org_id, property_id, code, floor, default_rent, occupancy)
            values (%L, %L, '998', 1, -1, 'vacant') $$,
         tests.id('org_a'), tests.id('prop_a1')),
  '23514', null, 'rent cannot be negative');
select throws_ok(
  format($$ insert into public.units (org_id, property_id, code, floor, default_rent, currency, occupancy)
            values (%L, %L, '997', 1, 1000, 'USD', 'vacant') $$,
         tests.id('org_a'), tests.id('prop_a1')),
  '23514', null, 'the currency is BDT');

-- Caretakers see only the properties they are scoped to.
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.properties), 1, 'staff_a1 sees one property');
select is((select count(*)::int from public.units), 2, 'staff_a1 sees its two units');
select tests.authenticate_as('staff_a2');
select is((select count(*)::int from public.units), 1, 'staff_a2 sees its one unit');

select tests.authenticate_as('manager_a');
select is((select count(*)::int from public.units), 3, 'manager_a sees all of org A''s units');

-- Review focus 3: no membership, no rows, no error.
select tests.authenticate_as('nobody');
select is((select count(*)::int from public.properties) + (select count(*)::int from public.units),
  0, 'a signed-in user with no role sees nothing');

-- Tenancies (constraints are checked as the superuser, so RLS is not in the way).
select tests.clear_authentication();
select throws_ok(
  format($$ insert into public.tenancies (org_id, unit_id, tenant_name, phone, rent, started_on)
            values (%L, %L, 'X', '01712345678', 1000, '2026-02-01') $$,
         tests.id('org_a'), tests.id('unit_a1_102')),
  '23514', null, 'a phone number must be E.164');
select throws_ok(
  format($$ insert into public.tenancies (org_id, unit_id, tenant_name, rent, due_day, started_on)
            values (%L, %L, 'X', 1000, 29, '2026-02-01') $$,
         tests.id('org_a'), tests.id('unit_a1_102')),
  '23514', null, 'the due day is 1 to 28');
select throws_ok(
  format($$ insert into public.tenancies (org_id, unit_id, tenant_name, rent, started_on)
            values (%L, %L, 'X', 1000, '2026-02-01') $$,
         tests.id('org_a'), tests.id('unit_a1_101')),
  '23505', null, 'a unit has one current tenancy');
select throws_ok(
  format($$ insert into public.tenancies (org_id, unit_id, tenant_name, rent, started_on, ended_on)
            values (%L, %L, 'X', 1000, '2026-02-01', '2026-03-01') $$,
         tests.id('org_a'), tests.id('unit_b1_101')),
  '23503', null, 'a tenancy cannot point at another organization''s unit');

select tests.authenticate_as('owner_a');
select is((select count(*)::int from public.tenancies), 1, 'owner_a reads org A''s tenancy');
select is_empty(
  format($$ select 1 from public.tenancies where id = %L $$, tests.id('ten_b1_101')),
  'owner_a cannot read org B''s tenancy, even by its id');

select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.tenancies), 0, 'staff cannot read tenancies');
select is((select count(*)::int from public.tenancy_directory), 1, 'staff see the name-only directory');
select throws_ok($$ select phone from public.tenancy_directory $$, '42703', null,
  'the directory has no phone column');

select tests.authenticate_as('tenant_a');
select is((select count(*)::int from public.tenancies), 1, 'a tenant sees their own tenancy');
select is((select count(*)::int from public.units), 1, 'and their own unit');
select is((select count(*)::int from public.properties), 1, 'and their own building');

-- Review focus 4: staff in org A who is also a tenant in org B.
select tests.clear_authentication();
insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy)
values (tests.id('unit_b1_102'), tests.id('org_b'), tests.id('prop_b1'), '102', 1, 1000, 'occupied');
insert into public.tenancies (org_id, unit_id, tenant_user_id, tenant_name, rent, started_on)
values (tests.id('org_b'), tests.id('unit_b1_102'), tests.uid('staff_a1'), 'Staff A1 at home', 1000, '2026-01-01');
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.tenancies), 1, 'as a tenant they see only their own tenancy');
select is((select array_agg(name order by name) from public.properties), array['A1', 'B1'],
  'they see A1 (as staff) and B1 (as tenant), never A2');

select * from finish();
rollback;

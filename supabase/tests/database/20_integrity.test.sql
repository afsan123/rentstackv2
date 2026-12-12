begin;
select plan(10);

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

select * from finish();
rollback;

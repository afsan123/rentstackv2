-- create_property: all or nothing, and only for people who may write properties.
begin;
select plan(11);

select tests.seed_two_orgs();

select tests.authenticate_as('owner_a');
create temp table made on commit drop as
  select public.create_property(tests.id('org_a'), '  Noor House ', 'Mirpur',
    '[{"code":"1A","floor":1,"rent":1850000},{"code":"1B","floor":1,"rent":2000000}]'::jsonb) as id;
grant select on made to authenticated;

select isnt((select id from made), null, 'an owner creates a building');
select is((select name from public.properties where id = (select id from made)),
  'Noor House', 'the name is trimmed');
select is((select count(*)::int from public.units where property_id = (select id from made)),
  2, 'with all its units');
select is((select default_rent from public.units
           where property_id = (select id from made) and code = '1B'),
  2000000::bigint, 'each with its own rent in poisha');
select is((select min(occupancy) from public.units where property_id = (select id from made)),
  'vacant', 'new units start vacant');

-- All or nothing: a duplicate code undoes the building too.
select throws_ok(format(
  $$ select public.create_property(%L, 'Broken', 'Z', '[{"code":"1A","floor":1,"rent":1},{"code":"1A","floor":1,"rent":1}]'::jsonb) $$,
  tests.id('org_a')), '23505', null, 'duplicate unit codes are refused');
select is((select count(*)::int from public.properties where name = 'Broken'),
  0, 'and no half-built building is left behind');
select throws_ok(format($$ select public.create_property(%L, 'Empty', 'Z', '[]'::jsonb) $$,
  tests.id('org_a')), '22023', null, 'a building with no units is refused');

select throws_ok(format(
  $$ select public.create_property(%L, 'Into B', 'Z', '[{"code":"1A","floor":1,"rent":1}]'::jsonb) $$,
  tests.id('org_b')), '42501', null, 'an owner cannot build in another organization');

select tests.authenticate_as('staff_a1');
select throws_ok(format(
  $$ select public.create_property(%L, 'By staff', 'Z', '[{"code":"1A","floor":1,"rent":1}]'::jsonb) $$,
  tests.id('org_a')), '42501', null, 'staff cannot create a building');

select tests.authenticate_as_anon();
select throws_ok(format(
  $$ select public.create_property(%L, 'By anon', 'Z', '[{"code":"1A","floor":1,"rent":1}]'::jsonb) $$,
  tests.id('org_a')), '42501', null, 'anon cannot create a building');

select * from finish();
rollback;

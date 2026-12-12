begin;
select plan(8);

select tests.seed_two_orgs();

select is(
  (select count(*)::int from public.role_capabilities where role = 'owner'),
  6, 'owner has all six capabilities');
select is(
  (select count(*)::int from public.role_capabilities where role = 'manager'),
  5, 'manager has five');
select is(
  (select count(*)::int from public.role_capabilities where role = 'staff'),
  2, 'staff has two');
select is_empty(
  $$ select 1 from public.role_capabilities
     where role = 'manager' and capability = 'org.manage' $$,
  'manager cannot manage the organization');

select throws_ok(
  format($$ insert into public.memberships (org_id, user_id, role)
            values (%L, %L, 'staff') $$, tests.id('org_a'), tests.uid('staff_a1')),
  '23505', null, 'a user has at most one membership per organization');

select tests.authenticate_as('nobody');
select is((select count(*)::int from public.organizations), 0,
  'a user with no membership sees no organizations');
select is((select count(*)::int from public.memberships), 0,
  'a user with no membership sees no memberships');

select tests.authenticate_as('owner_a');
select is((select count(*)::int from public.organizations), 1,
  'a member sees only their own organization');

select * from finish();
rollback;

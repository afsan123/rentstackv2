begin;
select plan(8);

select tests.seed_two_orgs();

select is(
  (select count(*)::int from public.profiles where user_id = tests.uid('nobody')),
  1, 'a new auth user has a profile');

select tests.authenticate_as('nobody');
create temp table made on commit drop as
  select public.create_organization('  Green Villa ') as id;
grant select on made to authenticated;

select isnt((select id from made), null, 'create_organization returns the new id');
select is((select name from public.organizations where id = (select id from made)),
  'Green Villa', 'the name is trimmed');
select ok(private.has_org_role((select id from made), '{owner}'), 'the caller is its owner');
select is((select count(*)::int from public.organizations), 1,
  'and sees only their own organization');

select throws_ok($$ select public.create_organization('   ') $$, '22023', null,
  'an empty name is rejected');

select tests.authenticate_as_anon();
select throws_ok($$ select public.create_organization('Nope') $$, '42501', null,
  'anon cannot create an organization');

select tests.clear_authentication();
select is(
  (select count(*)::int from public.audit_logs
   where table_name = 'organizations' and action = 'insert' and actor = tests.uid('nobody')),
  1, 'creating an organization is audited');

select * from finish();
rollback;

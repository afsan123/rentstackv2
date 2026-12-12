begin;
select plan(3);

select ok(true, 'pgTAP runs');
select isnt(tests.create_user('smoke'), null, 'can create a user');
select is(
  (select count(*)::int from auth.users where email = 'smoke@test.local'),
  1,
  'the user exists in auth.users'
);

select * from finish();
rollback;

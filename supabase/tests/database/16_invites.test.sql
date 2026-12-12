-- Invites: who may create them, who may accept, and what accepting does.
begin;
select plan(29);

select tests.seed_two_orgs();
-- 'nobody' signs in with a phone; 'tenant_new' will be linked to a tenancy by email.
update auth.users set phone = '8801711000001' where id = tests.uid('nobody');
select tests.create_user('invitee_email');
create temp table t_ids on commit drop as
  select tests.id('ten_open') as open_tenancy;
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_open'), tests.id('org_a'), tests.id('unit_a1_102'), 'Open', 1850000, '2026-02-01');

-- Creating
select tests.authenticate_as('owner_a');
create temp table made on commit drop as
  select public.create_invite(tests.id('org_a'), 'staff', null, '+880 1711-000001', null) as id;
grant select on made to authenticated;
select isnt((select id from made), null, 'an owner can invite staff by phone');
select is((select phone from public.invites where id = (select id from made)),
  '8801711000001', 'the phone is stored as digits');
select throws_ok(format($$ select public.create_invite(%L, 'owner', null, '8801711000009', null) $$, tests.id('org_a')),
  '22023', null, 'nobody is invited as an owner');
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000009', 'a@b.co') $$, tests.id('org_a')),
  '22023', null, 'a phone and an email together are rejected');
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, null, null) $$, tests.id('org_a')),
  '22023', null, 'no phone and no email is rejected');
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000009', null) $$, tests.id('org_b')),
  '42501', null, 'an owner cannot invite into another organization');
select throws_ok(format($$ select public.create_invite(%L, null, %L, '8801711000009', null) $$,
  tests.id('org_a'), tests.id('ten_b1_101')), '22023', null,
  'a tenancy of another organization is refused');

select tests.authenticate_as('manager_a');
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000009', null) $$, tests.id('org_a')),
  '42501', null, 'a manager cannot invite staff');
select lives_ok(format($$ select public.create_invite(%L, null, %L, null, 'tenant@example.com') $$,
  tests.id('org_a'), tests.id('ten_open')), 'a manager can invite a tenant');

select tests.authenticate_as('staff_a1');
select throws_ok(format($$ select public.create_invite(%L, null, %L, '8801711000009', null) $$,
  tests.id('org_a'), tests.id('ten_open')), '42501', null, 'staff cannot invite a tenant');

select tests.authenticate_as_anon();
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000009', null) $$, tests.id('org_a')),
  '42501', null, 'anon cannot create an invite');

-- Seeing
select tests.authenticate_as('nobody');
select is((select count(*)::int from public.my_invites()), 1, 'the invitee sees the invite for their phone');
select is((select count(*)::int from public.invites), 0, 'but cannot read the invites table');

select tests.authenticate_as('staff_b');
select is((select count(*)::int from public.my_invites()), 0, 'someone else sees no invites');
select throws_ok(format($$ select public.accept_invite(%L) $$, (select id from made)),
  '42501', null, 'someone else cannot accept it');

-- Accepting
select tests.authenticate_as('nobody');
select is(public.accept_invite((select id from made)), tests.id('org_a'), 'the invitee accepts');
select ok(private.has_org_role(tests.id('org_a'), '{staff}'), 'and is staff of that organization');
select throws_ok(format($$ select public.accept_invite(%L) $$, (select id from made)),
  '42501', null, 'an invite works once');

-- Expired
select tests.clear_authentication();
insert into public.invites (id, org_id, role, phone, invited_by, expires_at)
values (tests.id('inv_old'), tests.id('org_a'), 'staff', '8801711000001', tests.uid('owner_a'),
        now() - interval '1 day');
select tests.authenticate_as('nobody');
select throws_ok(format($$ select public.accept_invite(%L) $$, tests.id('inv_old')),
  '42501', null, 'an expired invite fails');

-- Staff are given buildings with the invite
select tests.authenticate_as('owner_a');
select throws_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000003', null, array[%L]::uuid[]) $$,
  tests.id('org_a'), tests.id('prop_b1')), '22023', null,
  'a building of another organization is refused');
select throws_ok(format($$ select public.create_invite(%L, 'manager', null, '8801711000003', null, array[%L]::uuid[]) $$,
  tests.id('org_a'), tests.id('prop_a1')), '22023', null,
  'only staff are given buildings');
select lives_ok(format($$ select public.create_invite(%L, 'staff', null, '8801711000004', null, array[%L, %L, %L]::uuid[]) $$,
  tests.id('org_a'), tests.id('prop_a1'), tests.id('prop_a2'), tests.id('prop_a1')),
  'an owner invites staff to two buildings');
select tests.clear_authentication();
update auth.users set phone = '8801711000004' where id = tests.uid('invitee_email');
select tests.authenticate_as('invitee_email');
select lives_ok(format($$ select public.accept_invite(%L) $$,
  (select id from public.my_invites() where org_name = 'Org A' and not is_tenant order by expires_at limit 1)),
  'the new caretaker accepts');
select tests.clear_authentication();
select is((select count(*)::int from public.member_property_scopes
           where user_id = tests.uid('invitee_email')), 2, 'and is assigned both buildings');
select ok(exists (select 1 from public.memberships
  where user_id = tests.uid('invitee_email') and role = 'staff'), 'as staff');

-- Tenant by email
select tests.clear_authentication();
update auth.users set email = 'tenant@example.com' where id = tests.uid('invitee_email');
select tests.authenticate_as('invitee_email');
select is((select is_tenant from public.my_invites()), true, 'a tenant invite is marked as one');
select lives_ok(format($$ select public.accept_invite(%L) $$,
  (select id from public.my_invites())), 'the tenant accepts');
select is((select tenant_user_id from public.tenancies where id = tests.id('ten_open')),
  tests.uid('invitee_email'), 'and is linked to the tenancy');

select tests.clear_authentication();
select is((select count(*)::int from public.audit_logs
  where table_name = 'invites' and action = 'insert' and actor in (tests.uid('owner_a'), tests.uid('manager_a'))),
  3, 'invites are audited');

select * from finish();
rollback;

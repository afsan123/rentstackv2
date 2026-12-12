begin;
select plan(17);

select tests.seed_two_orgs();

select tests.authenticate_as('owner_a');
select ok(private.has_org_role(tests.id('org_a'), '{owner}'), 'owner is an owner of org A');
select ok(not private.has_org_role(tests.id('org_b'), '{owner}'), 'and not of org B');
select ok(private.has_org_capability(tests.id('org_a'), 'org.manage'), 'owner can manage org A');

select tests.authenticate_as('manager_a');
select ok(not private.has_org_capability(tests.id('org_a'), 'org.manage'),
  'a manager cannot manage the organization');
select ok(private.has_org_capability(tests.id('org_a'), 'finance.write'),
  'a manager can write finance');

select tests.authenticate_as('staff_a1');
select ok(not private.has_org_capability(tests.id('org_a'), 'tenant.pii.read'),
  'staff cannot read tenant personal data');

select tests.authenticate_as_anon();
select throws_ok(
  format($$ select private.has_org_role(%L, '{owner}') $$, tests.id('org_a')),
  '42501', null, 'anon cannot call the helpers');
select tests.clear_authentication();

select is_empty(
  $$ select p.proname from pg_proc p
     where p.pronamespace = 'private'::regnamespace
       and (p.proname like 'has\_%' or p.proname like 'is\_%')
       and (p.provolatile <> 's'
            or not p.prosecdef
            or not exists (select 1 from unnest(coalesce(p.proconfig, '{}')) c
                           where c like 'search_path=%')) $$,
  'every helper is stable, security definer and has a fixed search_path');

select tests.authenticate_as('staff_a1');
select ok(private.has_property_perm(tests.id('prop_a1'), 'ops.task'), 'staff_a1 may do ops in A1');
select ok(not private.has_property_perm(tests.id('prop_a2'), 'ops.task'), 'but not in A2');
select ok(not private.has_property_perm(tests.id('prop_a1'), 'property.write'), 'and cannot edit A1');
select tests.authenticate_as('manager_a');
select ok(private.has_property_perm(tests.id('prop_a2'), 'property.write'), 'manager_a edits every property');
select tests.clear_authentication();

select tests.authenticate_as('tenant_a');
select ok(private.is_tenant_of_unit(tests.id('unit_a1_101')), 'tenant_a lives in A1-101');
select ok(not private.is_tenant_of_unit(tests.id('unit_a1_102')), 'but not A1-102');
select tests.authenticate_as('owner_a');
select ok(not private.is_tenant_of_unit(tests.id('unit_a1_101')), 'an owner is not a tenant of it');
select tests.clear_authentication();

-- Review focus 2: revoking a membership works on the very next statement.
select tests.authenticate_as('staff_a1');
select ok(private.has_org_role(tests.id('org_a'), '{staff}'), 'staff_a1 is staff before revocation');
select tests.clear_authentication();
delete from public.memberships
where user_id = tests.uid('staff_a1') and org_id = tests.id('org_a');
select tests.authenticate_as('staff_a1');
select ok(not private.has_org_role(tests.id('org_a'), '{staff}'),
  'after the membership is deleted, the same session has no access');
select tests.clear_authentication();

select * from finish();
rollback;

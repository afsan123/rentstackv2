-- Every persona x every table (and the directory function) x select/insert/update/delete, against the
-- persona's own organization and against the other one. A new table in
-- `public` is not done until it has a row in `kind_expects` below (the guard
-- test at the end fails if one is missing).
begin;
select no_plan();

select tests.seed_two_orgs();
-- An ended tenancy with no ledger entries in each organization: the books of a
-- tenancy that has entries are kept, so only these can be deleted.
insert into public.tenancies (org_id, unit_id, tenant_name, rent, started_on, ended_on) values
  (tests.id('org_a'), tests.id('unit_a1_102'), 'Past A', 1, '2026-01-01', '2026-02-28'),
  (tests.id('org_b'), tests.id('unit_b1_102'), 'Past B', 1, '2026-01-01', '2026-02-28');

-- A bill for each organization's seeded charge, and a payment channel, so
-- the billing tables have rows to read.
insert into public.bills (org_id, tenancy_id, period, due_date, charge_entry_id)
select e.org_id, e.tenancy_id, e.period, e.period + 9, e.id
from public.journal_entries e where e.kind = 'charge';
insert into public.payment_channels (org_id, channel, account) values
  (tests.id('org_a'), 'bkash', '01711111111'), (tests.id('org_b'), 'bkash', '01822222222');
-- A submitted claim on each bill, so the claims table has rows to read.
insert into public.payment_claims (org_id, bill_id, tenancy_id, channel, amount, trx_id)
select b.org_id, b.id, b.tenancy_id, 'bkash', 100, 'SEED' || b.org_id::text from public.bills b;
-- A receipt for each (never issued this way outside tests) and a counter row.
insert into public.receipts (org_id, claim_id, bill_id, tenancy_id, seq, number, amount, channel, paid_on)
select c.org_id, c.id, c.bill_id, c.tenancy_id, 1, 'R-000001', 100, 'bkash', '2026-02-05'
from public.payment_claims c;
insert into public.receipt_counters (org_id, last_number)
select distinct org_id, 1 from public.payment_claims;

-- What each kind of persona may do on its own organization's rows.
-- s = select, i = insert, u = update, d = delete. Anything not listed is denied,
-- and every persona is denied everything on the other organization's rows.
create temp table kind_expects (kind text, tbl text, ops text);
insert into kind_expects values
  ('owner',   'organizations',         's'),
  ('owner',   'memberships',           'siud'),
  ('owner',   'properties',            'siud'),
  ('owner',   'units',                 'siud'),
  ('owner',   'member_property_scopes','sid'),
  ('owner',   'tenancies',             'siud'),
  ('owner',   'tenancy_directory',     's'),
  ('owner',   'audit_logs',            's'),
  ('owner',  'invites',                's'),
  ('manager', 'organizations',         's'),
  ('manager', 'memberships',           's'),
  ('manager', 'properties',            'siud'),
  ('manager', 'units',                 'siud'),
  ('manager', 'member_property_scopes',''),
  ('manager', 'tenancies',             'siud'),
  ('manager', 'tenancy_directory',     's'),
  ('manager', 'audit_logs',            ''),
  ('manager','invites',                's'),
  ('staff',   'organizations',         's'),
  ('staff',   'memberships',           's'),
  ('staff',   'properties',            's'),
  ('staff',   'units',                 's'),
  ('staff',   'member_property_scopes','s'),
  ('staff',   'tenancies',             ''),
  ('staff',   'tenancy_directory',     's'),
  ('staff',   'audit_logs',            ''),
  ('staff',  'invites',                ''),
  ('tenant',  'organizations',         ''),
  ('tenant',  'memberships',           ''),
  ('tenant',  'properties',            's'),
  ('tenant',  'units',                 's'),
  ('tenant',  'member_property_scopes',''),
  ('tenant',  'tenancies',             's'),
  ('tenant',  'tenancy_directory',     ''),
  ('tenant',  'audit_logs',            ''),
  ('tenant', 'invites',                ''),
  ('nobody',  'organizations',         ''),
  ('nobody',  'memberships',           ''),
  ('nobody',  'properties',            ''),
  ('nobody',  'units',                 ''),
  ('nobody',  'member_property_scopes',''),
  ('nobody',  'tenancies',             ''),
  ('nobody',  'tenancy_directory',     ''),
  ('nobody',  'audit_logs',            ''),
  ('nobody', 'invites',                ''),
  ('anon',    'organizations',         ''),
  ('anon',    'memberships',           ''),
  ('anon',    'properties',            ''),
  ('anon',    'units',                 ''),
  ('anon',    'member_property_scopes',''),
  ('anon',    'tenancies',             ''),
  ('anon',    'tenancy_directory',     ''),
  ('anon',    'audit_logs',            ''),
  ('anon',   'invites',                '');

insert into kind_expects values
  ('owner', 'journal_entries', 's'),
  ('owner', 'journal_lines', 's'),
  ('owner', 'tenancy_balances', 's'),
  ('manager', 'journal_entries', 's'),
  ('manager', 'journal_lines', 's'),
  ('manager', 'tenancy_balances', 's'),
  ('staff', 'journal_entries', ''),
  ('staff', 'journal_lines', ''),
  ('staff', 'tenancy_balances', ''),
  ('tenant', 'journal_entries', 's'),
  ('tenant', 'journal_lines', 's'),
  ('tenant', 'tenancy_balances', 's'),
  ('nobody', 'journal_entries', ''),
  ('nobody', 'journal_lines', ''),
  ('nobody', 'tenancy_balances', ''),
  ('anon', 'journal_entries', ''),
  ('anon', 'journal_lines', ''),
  ('anon', 'tenancy_balances', '');

insert into kind_expects values
  ('owner', 'bills', 's'),
  ('owner', 'bill_summaries', 's'),
  ('owner', 'bill_links', ''),
  ('owner', 'sms_outbox', ''),
  ('owner', 'payment_channels', 's'),
  ('manager', 'bills', 's'),
  ('manager', 'bill_summaries', 's'),
  ('manager', 'bill_links', ''),
  ('manager', 'sms_outbox', ''),
  ('manager', 'payment_channels', 's'),
  ('staff', 'bills', ''),
  ('staff', 'bill_summaries', ''),
  ('staff', 'bill_links', ''),
  ('staff', 'sms_outbox', ''),
  ('staff', 'payment_channels', ''),
  ('tenant', 'bills', 's'),
  ('tenant', 'bill_summaries', 's'),
  ('tenant', 'bill_links', ''),
  ('tenant', 'sms_outbox', ''),
  ('tenant', 'payment_channels', ''),
  ('nobody', 'bills', ''),
  ('nobody', 'bill_summaries', ''),
  ('nobody', 'bill_links', ''),
  ('nobody', 'sms_outbox', ''),
  ('nobody', 'payment_channels', ''),
  ('anon', 'bills', ''),
  ('anon', 'bill_summaries', ''),
  ('anon', 'bill_links', ''),
  ('anon', 'sms_outbox', ''),
  ('anon', 'payment_channels', ''),
  ('owner', 'payment_claims', 's'),
  ('manager', 'payment_claims', 's'),
  ('staff', 'payment_claims', ''),
  ('tenant', 'payment_claims', 's'),
  ('nobody', 'payment_claims', ''),
  ('anon', 'payment_claims', ''),
  ('owner', 'receipts', 's'),
  ('owner', 'receipt_counters', ''),
  ('manager', 'receipts', 's'),
  ('manager', 'receipt_counters', ''),
  ('staff', 'receipts', ''),
  ('staff', 'receipt_counters', ''),
  ('tenant', 'receipts', 's'),
  ('tenant', 'receipt_counters', ''),
  ('nobody', 'receipts', ''),
  ('nobody', 'receipt_counters', ''),
  ('anon', 'receipts', ''),
  ('anon', 'receipt_counters', '');

-- Where a persona differs from their kind. staff_a2 is scoped to A2, which has
-- no tenancy, so the name directory (A1's tenant) is empty for them.
create temp table persona_overrides (persona text, tbl text, ops text);
insert into persona_overrides values ('staff_a2', 'tenancy_directory', '');

-- The statement that exercises one operation on one table, aimed at one
-- organization ('a' or 'b'). The same statement is run by every persona.
create function pg_temp.probe(p_tbl text, p_op text, t text) returns text
language plpgsql as $f$
declare
  org uuid := tests.id('org_' || t);
  prop uuid := tests.id('prop_' || t || '1');
  prop2 uuid := tests.id('prop_' || t || '2');
  unit102 uuid := tests.id('unit_' || t || '1_102');
  ten uuid := tests.id('ten_' || t || '1_101');
  staff uuid := tests.uid(case t when 'a' then 'staff_a1' else 'staff_b' end);
begin
  if p_op = 's' then
    if p_tbl = 'organizations' then
      return format('select 1 from public.organizations where id = %L', org);
    end if;
    if p_tbl = 'tenancy_directory' then
      return format('select 1 from public.tenancy_directory() where org_id = %L', org);
    end if;
    return format('select 1 from public.%I where org_id = %L', p_tbl, org);
  end if;
  return case p_tbl || '.' || p_op
    when 'organizations.i' then $$insert into public.organizations (name) values ('x')$$
    when 'organizations.u' then format('update public.organizations set name = name where id = %L', org)
    when 'organizations.d' then format('delete from public.organizations where id = %L', org)
    when 'memberships.i' then format($$insert into public.memberships (org_id, user_id, role) values (%L, %L, 'staff')$$, org, tests.uid('nobody'))
    when 'memberships.u' then format($$update public.memberships set role = role where org_id = %L and role = 'staff'$$, org)
    when 'memberships.d' then format($$delete from public.memberships where org_id = %L and role = 'staff'$$, org)
    when 'properties.i' then format($$insert into public.properties (org_id, name, area) values (%L, 'N', 'Z')$$, org)
    when 'properties.u' then format('update public.properties set name = name where org_id = %L', org)
    when 'properties.d' then format('delete from public.properties where id = %L', prop2)
    when 'units.i' then format($$insert into public.units (org_id, property_id, code, floor, default_rent, occupancy) values (%L, %L, 'Z9', 1, 1, 'vacant')$$, org, prop)
    when 'units.u' then format('update public.units set floor = floor where org_id = %L', org)
    when 'units.d' then format('delete from public.units where org_id = %L and not exists (select 1 from public.tenancies t join public.journal_entries e on e.tenancy_id = t.id where t.unit_id = units.id)', org)
    when 'member_property_scopes.i' then format('insert into public.member_property_scopes (user_id, org_id, property_id) values (%L, %L, %L)', staff, org, prop2)
    when 'member_property_scopes.u' then format('update public.member_property_scopes set org_id = org_id where org_id = %L', org)
    when 'member_property_scopes.d' then format('delete from public.member_property_scopes where org_id = %L', org)
    when 'tenancies.i' then format($$insert into public.tenancies (org_id, unit_id, tenant_name, rent, started_on) values (%L, %L, 'N', 1, '2026-02-01')$$, org, unit102)
    when 'tenancies.u' then format('update public.tenancies set rent = rent where org_id = %L', org)
    when 'tenancies.d' then format('delete from public.tenancies where org_id = %L and not exists (select 1 from public.journal_entries e where e.tenancy_id = tenancies.id)', org)
    when 'invites.i' then format($$insert into public.invites (org_id, role, phone, invited_by) values (%L, 'staff', '8801700000099', %L)$$, org, staff)
    when 'invites.u' then format('update public.invites set phone = phone where org_id = %L', org)
    when 'invites.d' then format('delete from public.invites where org_id = %L', org)
    when 'journal_entries.i' then format($$insert into public.journal_entries (org_id, tenancy_id, kind) values (%L, %L, 'charge')$$, org, ten)
    when 'journal_entries.u' then format('update public.journal_entries set memo = memo where org_id = %L', org)
    when 'journal_entries.d' then format('delete from public.journal_entries where org_id = %L', org)
    when 'journal_lines.i' then format($$insert into public.journal_lines (entry_id, org_id, account, amount) values (%L, %L, 'received', 1)$$, tests.id('none'), org)
    when 'journal_lines.u' then format('update public.journal_lines set amount = amount where org_id = %L', org)
    when 'journal_lines.d' then format('delete from public.journal_lines where org_id = %L', org)
    when 'tenancy_balances.i' then format('insert into public.tenancy_balances (org_id, tenancy_id) values (%L, %L)', org, ten)
    when 'tenancy_balances.u' then format('update public.tenancy_balances set owed = owed where org_id = %L', org)
    when 'tenancy_balances.d' then format('delete from public.tenancy_balances where org_id = %L', org)
    when 'bills.i' then format($$insert into public.bills (org_id, tenancy_id, period, due_date) values (%L, %L, '2026-02-01', '2026-02-10')$$, org, ten)
    when 'bills.u' then format('update public.bills set due_date = due_date where org_id = %L', org)
    when 'bills.d' then format('delete from public.bills where org_id = %L', org)
    when 'bill_summaries.i' then format('insert into public.bill_summaries (org_id, tenancy_id) values (%L, %L)', org, ten)
    when 'bill_summaries.u' then format('update public.bill_summaries set owed = owed where org_id = %L', org)
    when 'bill_summaries.d' then format('delete from public.bill_summaries where org_id = %L', org)
    when 'bill_links.i' then format($$insert into public.bill_links (org_id, bill_id, token_hash, expires_at) values (%L, %L, '\x01', now())$$, org, tests.id('none'))
    when 'bill_links.u' then format('update public.bill_links set opened_at = now() where org_id = %L', org)
    when 'bill_links.d' then format('delete from public.bill_links where org_id = %L', org)
    when 'sms_outbox.i' then format($$insert into public.sms_outbox (org_id, bill_id, to_phone) values (%L, %L, '1')$$, org, tests.id('none'))
    when 'sms_outbox.u' then format('update public.sms_outbox set attempts = attempts where org_id = %L', org)
    when 'sms_outbox.d' then format('delete from public.sms_outbox where org_id = %L', org)
    when 'receipts.i' then format($$insert into public.receipts (org_id, claim_id, bill_id, tenancy_id, seq, number, amount, channel, paid_on) values (%L, %L, %L, %L, 9, 'X', 1, 'cash', '2026-02-05')$$, org, tests.id('none'), tests.id('none'), ten)
    when 'receipts.u' then format('update public.receipts set amount = amount where org_id = %L', org)
    when 'receipts.d' then format('delete from public.receipts where org_id = %L', org)
    when 'receipt_counters.i' then format('insert into public.receipt_counters (org_id, last_number) values (%L, 5)', org)
    when 'receipt_counters.u' then format('update public.receipt_counters set last_number = last_number where org_id = %L', org)
    when 'receipt_counters.d' then format('delete from public.receipt_counters where org_id = %L', org)
    when 'payment_claims.i' then format($$insert into public.payment_claims (org_id, bill_id, tenancy_id, channel, amount, trx_id) values (%L, %L, %L, 'bkash', 1, 'X')$$, org, tests.id('none'), ten)
    when 'payment_claims.u' then format('update public.payment_claims set amount = amount where org_id = %L', org)
    when 'payment_claims.d' then format('delete from public.payment_claims where org_id = %L', org)
    when 'payment_channels.i' then format($$insert into public.payment_channels (org_id, channel, account) values (%L, 'rocket', '1')$$, org)
    when 'payment_channels.u' then format('update public.payment_channels set account = account where org_id = %L', org)
    when 'payment_channels.d' then format('delete from public.payment_channels where org_id = %L', org)
    when 'audit_logs.i' then $$insert into public.audit_logs (table_name, action) values ('x', 'insert')$$
    when 'audit_logs.u' then format('update public.audit_logs set action = action where org_id = %L', org)
    when 'audit_logs.d' then format('delete from public.audit_logs where org_id = %L', org)
  end;
end $f$;

create temp table matrix_results (
  persona text, target text, tbl text, op text, expected text, got text
);

do $run$
declare
  p record; k record; o text; tgt text; sql text; want boolean;
begin
  for p in select * from (values
      ('owner_a', 'a', 'owner'), ('manager_a', 'a', 'manager'),
      ('staff_a1', 'a', 'staff'), ('staff_a2', 'a', 'staff'),
      ('tenant_a', 'a', 'tenant'),
      ('owner_b', 'b', 'owner'), ('staff_b', 'b', 'staff'),
      ('nobody', null, 'nobody'), ('anon', null, 'anon')
    ) as v(name, org, kind)
  loop
    for tgt in select unnest(array['a', 'b']) loop
      for k in select * from kind_expects where kind = p.kind loop
        foreach o in array case when k.tbl = 'tenancy_directory' then array['s']
                                else array['s', 'i', 'u', 'd'] end loop
          sql := pg_temp.probe(k.tbl, o, tgt);
          want := p.org = tgt and position(o in coalesce(
            (select po.ops from persona_overrides po
             where po.persona = p.name and po.tbl = k.tbl), k.ops)) > 0;
          insert into matrix_results values (
            p.name, tgt, k.tbl, o,
            case when want then 'allow' else 'deny' end,
            tests.as_try(p.name, sql));
        end loop;
      end loop;
    end loop;
  end loop;
end $run$;

select ok(
  expected = got,
  format('%s on %s: %s %s org %s', persona, tbl, expected, op, upper(target)))
from matrix_results
order by persona, tbl, target, op;

-- Cross-organization attacks, each a specific way to get at another
-- organization's data.
select is(tests.as_try('owner_a', format(
    $$ insert into public.units (org_id, property_id, code, floor, default_rent, occupancy)
       values (%L, %L, 'X1', 1, 1, 'vacant') $$, tests.id('org_b'), tests.id('prop_b1'))),
  'deny', 'owner_a cannot create a unit in org B, naming org B and its property');
select is(tests.as_try('owner_a', format(
    $$ update public.units set org_id = %L where id = %L $$,
    tests.id('org_b'), tests.id('unit_a1_101'))),
  'deny', 'owner_a cannot move a unit into org B');
select is(tests.as_try('owner_a', format(
    $$ select 1 from public.units where org_id = %L $$, tests.id('org_b'))),
  'deny', 'owner_a selecting org B''s units by filter gets nothing');
select is(tests.as_try('owner_a', format(
    $$ insert into public.memberships (org_id, user_id, role) values (%L, %L, 'owner') $$,
    tests.id('org_b'), tests.uid('owner_a'))),
  'deny', 'owner_a cannot add themselves to org B');
select is(tests.as_try('staff_a1', format(
    $$ select 1 from public.units where property_id = %L $$, tests.id('prop_a2'))),
  'deny', 'staff_a1 cannot read units of a property they are not scoped to');
select is(tests.as_try('tenant_a', format(
    $$ insert into public.tenancies (org_id, unit_id, tenant_user_id, tenant_name, rent, started_on)
       values (%L, %L, %L, 'Me', 1, '2026-02-01') $$,
    tests.id('org_a'), tests.id('unit_a1_102'), tests.uid('tenant_a'))),
  'deny', 'a tenant cannot give themselves a tenancy');
select is(tests.as_try('owner_b', format(
    $$ select 1 from public.audit_logs where org_id = %L $$, tests.id('org_a'))),
  'deny', 'owner_b cannot read org A''s audit log');
select is(tests.as_try('manager_a', format(
    $$ update public.memberships set role = 'owner' where user_id = %L $$, tests.uid('manager_a'))),
  'deny', 'a manager cannot promote themselves to owner');

-- Tables with no organization: reference data and people.
select is(tests.as_try('tenant_a', 'select 1 from public.role_capabilities'), 'allow',
  'any signed-in user can read the capability presets');
select is(tests.as_try('anon', 'select 1 from public.role_capabilities'), 'deny',
  'anon cannot');
select is(tests.as_try('owner_a', 'delete from public.role_capabilities'), 'deny',
  'nobody can edit the presets through the API');
select is(tests.as_try('owner_a', format($$ select 1 from public.profiles where user_id = %L $$, tests.uid('owner_a'))),
  'allow', 'a user reads their own profile');
select is(tests.as_try('owner_a', format($$ select 1 from public.profiles where user_id = %L $$, tests.uid('manager_a'))),
  'deny', 'but not another user''s');
select is(tests.as_try('owner_a', format($$ update public.profiles set display_name = 'Me' where user_id = %L $$, tests.uid('owner_a'))),
  'allow', 'a user edits their own display name');
select is(tests.as_try('owner_a', format($$ update public.profiles set display_name = 'X' where user_id = %L $$, tests.uid('manager_a'))),
  'deny', 'but not another user''s');
select is(tests.as_try('anon', 'select 1 from public.profiles'), 'deny', 'anon reads no profiles');

-- Guards: a new table or view cannot slip in unchecked.
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'p')
       and c.relname not in (select tbl from kind_expects)
       and c.relname not in ('profiles', 'role_capabilities') $$,
  'every table and view in public is in the matrix');
select is_empty(
  $$ select tablename from pg_tables where schemaname = 'public' and not rowsecurity $$,
  'row level security is on for every table');
select is_empty(
  $$ select c.relname from pg_class c
     where c.relnamespace = 'public'::regnamespace and c.relkind in ('r', 'v', 'p')
       and (has_table_privilege('anon', c.oid, 'select')
         or has_table_privilege('anon', c.oid, 'insert')
         or has_table_privilege('anon', c.oid, 'update')
         or has_table_privilege('anon', c.oid, 'delete')) $$,
  'anon holds no privilege on any table or view');

select * from finish();
rollback;

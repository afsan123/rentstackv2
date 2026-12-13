-- Receipts: they exist only after the owner confirms; a tenant reads only
-- their own; the bill link shows that bill's receipts and nothing else, and
-- every unusable token returns nothing.
begin;
select plan(26);

select tests.seed_two_orgs();
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_r'), tests.id('org_a'), tests.id('unit_a1_102'), 'Rent only', 1000000, '2026-01-01');

-- tenant_a's own tenancy (ten_a1_101, seeded) and a neighbour's (ten_r), each billed for March.
select tests.authenticate_as('owner_a');
select public.post_charges(tests.id('ten_a1_101'), '2026-03-01');
select public.post_charges(tests.id('ten_r'), '2026-03-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_' || t.k), tests.id('org_a'), t.ten, '2026-03-01', '2026-03-10', e.id
from (values ('own', tests.id('ten_a1_101')), ('r', tests.id('ten_r'))) as t(k, ten)
join public.journal_entries e on e.tenancy_id = t.ten and e.kind = 'charge' and e.period = '2026-03-01';
create temp table tok (k text primary key, token text) on commit drop;
grant select on tok to anon, authenticated;
insert into tok values
  ('own', private.new_bill_link(tests.id('org_a'), tests.id('bill_own'))),
  ('r', private.new_bill_link(tests.id('org_a'), tests.id('bill_r'))),
  ('exp', private.new_bill_link(tests.id('org_a'), tests.id('bill_own'))),
  ('rev', private.new_bill_link(tests.id('org_a'), tests.id('bill_own')));
update public.bill_links set expires_at = now() - interval '1 second'
  where token_hash = extensions.digest((select token from tok where k = 'exp'), 'sha256');
update public.bill_links set revoked_at = now()
  where token_hash = extensions.digest((select token from tok where k = 'rev'), 'sha256');
create temp table ids (k text primary key, id uuid) on commit drop;
grant select, insert on ids to anon, authenticated;

select is(has_function_privilege('anon', 'public.get_receipt_by_token(text)', 'execute'), true,
  'anon can execute get_receipt_by_token');
select is(has_table_privilege('anon', 'public.receipts', 'select'), false, 'anon holds no privilege on receipts');
select is(has_table_privilege('authenticated', 'public.receipt_counters', 'select'), false,
  'nobody reads the counter');

-- Before the owner confirms: a claim exists, a receipt does not.
select tests.authenticate_as_anon();
insert into ids select 'c_own', public.submit_payment_claim((select token from tok where k = 'own'), 'bkash', 700000, 'RCPT-1', null);
insert into ids select 'c_r', public.submit_payment_claim((select token from tok where k = 'r'), 'nagad', 400000, 'RCPT-2', null);
select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'own'))), 0,
  'no receipt while the claim waits');
select tests.authenticate_as('owner_a');
insert into ids select 'r_own', public.confirm_claim((select id from ids where k = 'c_own'));
insert into ids select 'r_r', public.confirm_claim((select id from ids where k = 'c_r'));
select tests.authenticate_as_anon();

select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'own'))), 1,
  'after confirming, the bill link shows the receipt');
select is((select number || '/' || amount || '/' || channel || '/' || trx_id
  from public.get_receipt_by_token((select token from tok where k = 'own'))),
  'R-000001/700000/bkash/RCPT-1', 'with its number, amount, channel and TrxID');
select is((select remaining from public.get_receipt_by_token((select token from tok where k = 'r'))),
  600000::bigint, 'remaining: 10,000 billed, 4,000 paid, 6,000 left');
select is((select unit || '/' || building from public.get_receipt_by_token((select token from tok where k = 'r'))),
  '102/A1', 'it names the unit and the building');
select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'r'))
  where number = 'R-000001'), 0, 'one bill''s link never shows another bill''s receipt');

-- Unusable tokens return nothing, the same way
select is((select count(*)::int from public.get_receipt_by_token(null)), 0, 'a null token');
select is((select count(*)::int from public.get_receipt_by_token('abc')), 0, 'a short token');
select is((select count(*)::int from public.get_receipt_by_token(repeat('0', 64))), 0, 'an unknown token');
select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'exp'))), 0,
  'an expired token');
select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'rev'))), 0,
  'a revoked token');

-- A voided receipt is not shown
select tests.clear_authentication();
update public.receipts set voided_at = now(), void_reason = 'reversed'
  where id = (select id from ids where k = 'r_own');
select tests.authenticate_as_anon();
select is((select count(*)::int from public.get_receipt_by_token((select token from tok where k = 'own'))), 0,
  'a void receipt drops off the bill link');

-- Tenants read their own receipts only
select tests.authenticate_as('tenant_a');
select is((select count(*)::int from public.receipts), 1, 'tenant_a reads exactly one receipt: their own');
select is((select count(*)::int from public.receipts where id = (select id from ids where k = 'r_r')), 0,
  'not the neighbour''s');

-- get_receipt: one receipt for a signed-in person who may read it
select tests.clear_authentication();
update public.receipts set voided_at = null, void_reason = null where id = (select id from ids where k = 'r_own');
select is(has_function_privilege('anon', 'public.get_receipt(uuid)', 'execute'), false, 'anon cannot execute get_receipt');
select tests.authenticate_as('owner_a');
select is((select number || '/' || amount || '/' || voided from public.get_receipt((select id from ids where k = 'r_own'))),
  'R-000001/700000/false', 'an owner reads a receipt');
select tests.authenticate_as('tenant_a');
select is((select number from public.get_receipt((select id from ids where k = 'r_own'))), 'R-000001',
  'the tenant reads their own');
select is((select count(*)::int from public.get_receipt((select id from ids where k = 'r_r'))), 0,
  'but not the neighbour''s');
select tests.authenticate_as('owner_b');
select is((select count(*)::int from public.get_receipt((select id from ids where k = 'r_own'))), 0,
  'another organization''s owner gets nothing');
select tests.authenticate_as('staff_a1');
select is((select count(*)::int from public.get_receipt((select id from ids where k = 'r_own'))), 0,
  'a caretaker gets nothing');
select is((select count(*)::int from public.get_receipt(tests.id('none'))), 0, 'an unknown id gets nothing');
select is((select count(*)::int from public.get_receipt(null)), 0, 'a null id gets nothing');
select tests.clear_authentication();
update public.receipts set voided_at = now(), void_reason = 'reversed' where id = (select id from ids where k = 'r_own');
select tests.authenticate_as('owner_a');
select is((select voided from public.get_receipt((select id from ids where k = 'r_own'))), true,
  'an owner still sees a void receipt, marked void');

select * from finish();
rollback;

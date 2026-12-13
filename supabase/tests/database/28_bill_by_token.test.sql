-- Reading a bill from a link: the tenant page calls get_bill_by_token as anon.
-- A good token returns that one bill (items from the ledger, the owner's
-- channels); every unusable token returns nothing, the same way, without
-- raising; opened_at is set once; anon still holds no table privilege.
begin;
select plan(51);

select tests.seed_two_orgs();
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, service_charge, due_day, started_on)
values (tests.id('ten_f'), tests.id('org_a'), tests.id('unit_a2_101'), 'Fifo', '+8801712345678',
  1850000, 200000, 10, '2026-01-01');
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_r'), tests.id('org_a'), tests.id('unit_a1_102'), 'Rent only', 1000000, '2026-01-01');
insert into public.payment_channels (org_id, channel, account)
values (tests.id('org_a'), 'bkash', '01711111111'), (tests.id('org_a'), 'bank', 'DBBL 123'),
       (tests.id('org_b'), 'nagad', '01999999999');

-- Bill F: rent + service, a surcharge and a discount. Bill R: rent only. Bill B: org B.
select tests.authenticate_as('owner_a');
select public.post_charges(tests.id('ten_f'), '2026-03-01');
select public.post_adjustment(tests.id('ten_f'), '2026-03-01', 'Late fee', 50000);
select public.post_adjustment(tests.id('ten_f'), '2026-03-01', 'Goodwill', -30000);
select public.post_charges(tests.id('ten_r'), '2026-03-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_' || t.k), t.org, t.ten, '2026-03-01', '2026-03-10', e.id
from (values ('f', tests.id('org_a'), tests.id('ten_f')),
             ('r', tests.id('org_a'), tests.id('ten_r')),
             ('b', tests.id('org_b'), tests.id('ten_b1_101'))) as t(k, org, ten)
join public.journal_entries e on e.tenancy_id = t.ten and e.kind = 'charge'
  and (e.period = '2026-03-01' or t.k = 'b');
-- (org B's seeded charge is for 2026-01; its bill is only a stand-in.)

create temp table tok (k text primary key, token text) on commit drop;
grant select on tok to anon, authenticated;
insert into tok values
  ('f', private.new_bill_link(tests.id('org_a'), tests.id('bill_f'))),
  ('r', private.new_bill_link(tests.id('org_a'), tests.id('bill_r'))),
  ('b', private.new_bill_link(tests.id('org_b'), tests.id('bill_b'))),
  ('exp', private.new_bill_link(tests.id('org_a'), tests.id('bill_r'))),
  ('rev', private.new_bill_link(tests.id('org_a'), tests.id('bill_r')));
update public.bill_links set expires_at = now() - interval '1 second'
  where token_hash = extensions.digest((select token from tok where k = 'exp'), 'sha256');
update public.bill_links set revoked_at = now()
  where token_hash = extensions.digest((select token from tok where k = 'rev'), 'sha256');

-- Grants
select is(has_function_privilege('anon', 'public.get_bill_by_token(text)', 'execute'), true,
  'anon can execute get_bill_by_token');
select is(has_function_privilege('authenticated', 'public.get_bill_by_token(text)', 'execute'), true,
  'authenticated can too');
select is(has_function_privilege('public', 'public.get_bill_by_token(text)', 'execute'), false,
  'public cannot (grants are explicit)');
select is(has_table_privilege('anon', 'public.bill_links', 'select')
  or has_table_privilege('anon', 'public.bills', 'select')
  or has_table_privilege('anon', 'public.payment_channels', 'select'), false,
  'anon holds no privilege on the tables behind it');

-- A good token
select tests.authenticate_as_anon();
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'f'))), 1,
  'a good token returns one row');
select is((select token from public.get_bill_by_token((select token from tok where k = 'f'))),
  (select token from tok where k = 'f'), 'the row carries the token');
select is((select unit from public.get_bill_by_token((select token from tok where k = 'f'))),
  '101', 'unit is the unit code');
select is((select building from public.get_bill_by_token((select token from tok where k = 'f'))),
  'A2', 'building is the property name');
select is((select period from public.get_bill_by_token((select token from tok where k = 'f'))),
  '2026-03-01'::date, 'period');
select is((select due_date from public.get_bill_by_token((select token from tok where k = 'f'))),
  '2026-03-10'::date, 'due date');
select is((select jsonb_agg(i order by i ->> 'kind', (i ->> 'amount')::bigint)
  from public.get_bill_by_token((select token from tok where k = 'f')) g, jsonb_array_elements(g.items) i),
  '[{"kind":"adjustment","amount":-30000,"note":"Goodwill"},
    {"kind":"adjustment","amount":50000,"note":"Late fee"},
    {"kind":"rent","amount":1850000,"note":null},
    {"kind":"serviceCharge","amount":200000,"note":null}]'::jsonb,
  'items: rent, service and each adjustment with its reason; a discount is negative');
select is((select i ->> 'kind' from public.get_bill_by_token((select token from tok where k = 'f')) g,
  jsonb_array_elements(g.items) with ordinality t(i, n) where n = 1), 'rent', 'rent comes first');
select is((select i ->> 'kind' from public.get_bill_by_token((select token from tok where k = 'f')) g,
  jsonb_array_elements(g.items) with ordinality t(i, n) where n = 2), 'serviceCharge', 'then the service charge');
select is((select total from public.get_bill_by_token((select token from tok where k = 'f'))),
  2070000::bigint, 'total is the sum of the items');
select is((select channels from public.get_bill_by_token((select token from tok where k = 'f'))),
  '[{"channel":"bkash","account":"01711111111"},{"channel":"bank","account":"DBBL 123"}]'::jsonb,
  'channels are the bill''s own organization''s, in a fixed order');
select is((select has_pending_claim from public.get_bill_by_token((select token from tok where k = 'f'))),
  false, 'no pending claim yet');
select is((select items from public.get_bill_by_token((select token from tok where k = 'r'))),
  '[{"kind":"rent","amount":1000000,"note":null}]'::jsonb,
  'a rent-only bill has one item');
select is((select total from public.get_bill_by_token((select token from tok where k = 'r'))),
  1000000::bigint, 'and its total');

-- Same total as the ledger's own view
select tests.authenticate_as('owner_a');
select is((select total from public.bill_summaries where bill_id = tests.id('bill_f')),
  2070000::bigint, 'the ledger summary agrees with the total');
select tests.authenticate_as_anon();

-- opened_at is set once
select tests.clear_authentication();
select is((select opened_at is not null from public.bill_links
  where token_hash = extensions.digest((select token from tok where k = 'f'), 'sha256')), true,
  'opened_at is set by the first read');
update public.bill_links set opened_at = '2026-01-01 00:00+00'
  where token_hash = extensions.digest((select token from tok where k = 'f'), 'sha256');
select tests.authenticate_as_anon();
select lives_ok($$ select * from public.get_bill_by_token((select token from tok where k = 'f')) $$, 'a second read does not raise');
select tests.clear_authentication();
select is((select opened_at from public.bill_links
  where token_hash = extensions.digest((select token from tok where k = 'f'), 'sha256')),
  '2026-01-01 00:00+00'::timestamptz, 'a second read leaves opened_at alone');
-- Unusable tokens: nothing, and no error
select tests.authenticate_as_anon();
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'exp'))), 0,
  'an expired token returns nothing');
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'rev'))), 0,
  'a revoked token returns nothing');
select is((select count(*)::int from public.get_bill_by_token(repeat('a', 64))), 0,
  'an unknown 64-hex token returns nothing');
select is((select count(*)::int from public.get_bill_by_token('')), 0, 'an empty token returns nothing');
select is((select count(*)::int from public.get_bill_by_token(null)), 0, 'a null token returns nothing');
select is((select count(*)::int from public.get_bill_by_token('a')), 0, 'a 1-character token returns nothing');
select is((select count(*)::int from public.get_bill_by_token(repeat('a', 500))), 0,
  'a 500-character token returns nothing');
select is((select count(*)::int from public.get_bill_by_token(repeat('g', 64))), 0,
  'a 64-character non-hex token returns nothing');
select is((select count(*)::int from public.get_bill_by_token(upper((select token from tok where k = 'r')))), 0,
  'upper-case hex is not the token');
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'r') || ' ')), 0,
  'a token with trailing space returns nothing');
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'r') || E'\n')), 0,
  'a token with a trailing newline returns nothing');
select is((select count(*)::int from public.get_bill_by_token('%')), 0, 'a wildcard returns nothing');

select tests.clear_authentication();
select is((select count(*)::int from public.bill_links l
  where l.opened_at is not null and l.token_hash in (
    extensions.digest((select token from tok where k = 'exp'), 'sha256'),
    extensions.digest((select token from tok where k = 'rev'), 'sha256'),
    extensions.digest(repeat('a', 64), 'sha256'))), 0,
  'unusable tokens never mark a link opened');
select tests.authenticate_as_anon();

-- Resend: the old link dies, the new one works
select tests.authenticate_as('owner_a');
select public.resend_bill(tests.id('bill_f'));
select tests.clear_authentication();
create temp table newtok on commit drop as
  select substring(body from '[0-9a-f]{64}') as token from public.sms_outbox
  where bill_id = tests.id('bill_f') order by created_at desc, id limit 1;
grant select on newtok to anon;
select tests.authenticate_as_anon();
select is((select count(*)::int from public.get_bill_by_token((select token from tok where k = 'f'))), 0,
  'after resend the old token returns nothing');
select is((select total from public.get_bill_by_token((select token from newtok))), 2070000::bigint,
  'and the new token returns the bill');

-- Org isolation: B's token never shows A's bill, and the reverse
select is((select array_agg(building) from public.get_bill_by_token((select token from tok where k = 'b'))),
  array['B1'], 'org B''s token returns org B''s bill only');
select is((select channels from public.get_bill_by_token((select token from tok where k = 'b'))),
  '[{"channel":"nagad","account":"01999999999"}]'::jsonb,
  'with org B''s channels, none of org A''s');

-- Paid and owed come from the ledger's own view, not from the bill
select tests.authenticate_as_anon();
select is((select paid from public.get_bill_by_token((select token from tok where k = 'r'))),
  0::bigint, 'an unpaid bill has paid 0');
select is((select owed from public.get_bill_by_token((select token from tok where k = 'r'))),
  1000000::bigint, 'and owes its total');

select tests.authenticate_as('owner_a');
select public.post_payment(tests.id('ten_r'), 400000, 'part-1');
select is((select (g.paid, g.owed) from public.get_bill_by_token((select token from tok where k = 'r')) g),
  (select (s.paid, s.owed) from public.bill_summaries s where s.bill_id = tests.id('bill_r')),
  'paid and owed match bill_summaries');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select is((select paid from public.get_bill_by_token((select token from tok where k = 'r'))),
  400000::bigint, 'a partly paid bill shows what was paid');
select is((select owed from public.get_bill_by_token((select token from tok where k = 'r'))),
  600000::bigint, 'and what is left');
select is((select total from public.get_bill_by_token((select token from tok where k = 'r'))),
  1000000::bigint, 'the month''s total is still the total');

select tests.authenticate_as('owner_a');
select public.post_payment(tests.id('ten_r'), 600000, 'part-2');
select tests.clear_authentication();
select tests.authenticate_as_anon();
select is((select paid from public.get_bill_by_token((select token from tok where k = 'r'))),
  1000000::bigint, 'a fully paid bill has paid = total');
select is((select owed from public.get_bill_by_token((select token from tok where k = 'r'))),
  0::bigint, 'and owes nothing');

-- An advance paid before billing covers the first bill, not the next
select tests.clear_authentication();
insert into public.units (id, org_id, property_id, code, floor, default_rent, occupancy)
values (tests.id('unit_adv'), tests.id('org_a'), tests.id('prop_a1'), '103', 1, 1000000, 'occupied');
insert into public.tenancies (id, org_id, unit_id, tenant_name, rent, started_on)
values (tests.id('ten_adv'), tests.id('org_a'), tests.id('unit_adv'), 'Ahead', 1000000, '2026-01-01');
select tests.authenticate_as('owner_a');
select public.post_payment(tests.id('ten_adv'), 1000000, 'ahead-1');
select public.post_charges(tests.id('ten_adv'), '2026-03-01');
select public.post_charges(tests.id('ten_adv'), '2026-04-01');
select tests.clear_authentication();
insert into public.bills (id, org_id, tenancy_id, period, due_date, charge_entry_id)
select tests.id('bill_adv' || to_char(e.period, 'MM')), e.org_id, e.tenancy_id, e.period,
  e.period + 9, e.id
from public.journal_entries e
where e.tenancy_id = tests.id('ten_adv') and e.kind = 'charge';
insert into tok values
  ('adv3', private.new_bill_link(tests.id('org_a'), tests.id('bill_adv03'))),
  ('adv4', private.new_bill_link(tests.id('org_a'), tests.id('bill_adv04')));
select tests.authenticate_as_anon();
select is((select paid from public.get_bill_by_token((select token from tok where k = 'adv3'))),
  1000000::bigint, 'the advance pays the first bill');
select is((select owed from public.get_bill_by_token((select token from tok where k = 'adv3'))),
  0::bigint, 'which owes nothing');
select is((select paid from public.get_bill_by_token((select token from tok where k = 'adv4'))),
  0::bigint, 'the next bill has nothing paid');
select is((select owed from public.get_bill_by_token((select token from tok where k = 'adv4'))),
  1000000::bigint, 'and owes its full total');

select * from finish();
rollback;

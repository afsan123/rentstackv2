-- Sending queued SMS: only the service role can claim and finish; a claim
-- takes unsent rows with a body, oldest first, at most five tries each;
-- finishing clears the body and stamps the bill, or keeps it for a retry.
begin;
select plan(36);

select tests.seed_two_orgs();
insert into public.tenancies (id, org_id, unit_id, tenant_name, phone, rent, started_on)
values (tests.id('ten_s1'), tests.id('org_a'), tests.id('unit_a1_102'), 'Sms One', '+8801711111111', 1000000, '2026-01-01'),
       (tests.id('ten_s2'), tests.id('org_a'), tests.id('unit_a2_101'), 'Sms Two', '+8801722222222', 1000000, '2026-01-01');
select tests.authenticate_as('owner_a');
select count(*) from public.run_billing(tests.id('org_a'), date_trunc('month', current_date)::date);
select tests.clear_authentication();
-- Keep only the two messages this test is about (the seed has other tenants).
delete from public.sms_outbox where to_phone not in ('+8801711111111', '+8801722222222');
-- run_billing leaves the bills unsent and the outbox bodies filled
select is((select count(*)::int from public.sms_outbox where body is not null and sent_at is null), 2,
  'two messages are waiting');
select is((select count(*)::int from public.bills where sent_at is not null), 0, 'no bill is marked sent yet');
update public.sms_outbox set created_at = now() - interval '1 hour'
where to_phone = '+8801722222222';  -- Sms Two is the older message

-- Who may call
select is(has_function_privilege('anon', 'public.claim_sms_batch(int)', 'execute'), false, 'anon cannot claim');
select is(has_function_privilege('authenticated', 'public.claim_sms_batch(int)', 'execute'), false, 'authenticated cannot claim');
select is(has_function_privilege('anon', 'public.finish_sms(uuid, text)', 'execute'), false, 'anon cannot finish');
select is(has_function_privilege('authenticated', 'public.finish_sms(uuid, text)', 'execute'), false, 'authenticated cannot finish');
select is(has_function_privilege('service_role', 'public.claim_sms_batch(int)', 'execute'), true, 'service_role can claim');
select is(has_function_privilege('service_role', 'public.finish_sms(uuid, text)', 'execute'), true, 'service_role can finish');
select tests.authenticate_as('owner_a');
select throws_ok($$ select * from public.claim_sms_batch(10) $$, '42501', null, 'an owner cannot claim');
select throws_ok($$ select public.finish_sms(gen_random_uuid(), null) $$, '42501', null, 'an owner cannot finish');
select tests.authenticate_as_anon();
select throws_ok($$ select * from public.claim_sms_batch(10) $$, '42501', null, 'anon cannot claim (call)');
select tests.clear_authentication();

-- Claiming
set local role service_role;
create temp table c1 on commit drop as select * from public.claim_sms_batch(1);
grant select on c1 to service_role;
select is((select count(*)::int from c1), 1, 'a limit of one returns one row');
select is((select to_phone from c1), '+8801722222222', 'the oldest message comes first');
select isnt((select body from c1), null, 'the claimed row carries its text');
reset role;
select is((select attempts from public.sms_outbox where id = (select id from c1)), 1, 'the claim counts an attempt');
select is((select attempts from public.sms_outbox where to_phone = '+8801711111111'), 0, 'the other row is untouched');

-- A claimed row is leased: a second claim right away does not take it again
set local role service_role;
create temp table c2 on commit drop as select * from public.claim_sms_batch(50);
grant select on c2 to service_role;
select is((select count(*)::int from c2), 1, 'a second claim takes only the row nobody holds');
select is((select to_phone from c2), '+8801711111111', 'and it is the other message');
reset role;
select isnt((select claimed_at from public.sms_outbox where id = (select id from c1)), null, 'a claim stamps claimed_at');
update public.sms_outbox set claimed_at = now() - interval '6 minutes' where id = (select id from c1);
set local role service_role;
select is((select count(*)::int from public.claim_sms_batch(50) where id = (select id from c1)), 1,
  'a lease older than five minutes has expired and the row is claimable again');
reset role;
select is((select attempts from public.sms_outbox where id = (select id from c1)), 2, 'the second claim counts another attempt');

-- Finishing
set local role service_role;
select public.finish_sms((select id from c1), null);
reset role;
select is((select body from public.sms_outbox where id = (select id from c1)), null, 'success clears the body');
select isnt((select sent_at from public.sms_outbox where id = (select id from c1)), null, 'success stamps sent_at');
select isnt((select b.sent_at from public.bills b join public.sms_outbox o on o.bill_id = b.id
  where o.id = (select id from c1)), null, 'success stamps the bill as sent');
select is((select count(*)::int from public.bills where sent_at is not null), 1, 'only that bill is stamped');
set local role service_role;
select is((select count(*)::int from public.claim_sms_batch(50) where id = (select id from c1)), 0,
  'a sent message is not claimed again');
select public.finish_sms((select id from c2), 'provider down');
reset role;
select isnt((select claimed_at from public.sms_outbox where id = (select id from c2)), null,
  'a failure keeps the lease: the five minutes are the wait before the next try');
set local role service_role;
select is((select count(*)::int from public.claim_sms_batch(50) where id = (select id from c2)), 0,
  'so a failed message is not claimed again at once');
reset role;
select results_eq($$ select last_error, sent_at is null, body is not null from public.sms_outbox
  where to_phone = '+8801711111111' $$, $$ values ('provider down'::text, true, true) $$,
  'a failure keeps the body and stores the error');
select is((select b.sent_at from public.bills b join public.sms_outbox o on o.bill_id = b.id
  where o.to_phone = '+8801711111111'), null, 'a failure leaves the bill unsent');

-- A late failure report cannot undo a sent row
set local role service_role;
select public.finish_sms((select id from c1), 'late error');
reset role;
select is((select last_error from public.sms_outbox where id = (select id from c1)), null, 'a failure after success changes nothing');

-- Retry cap: attempts stop at five, and the last failure drops the link
update public.sms_outbox set claimed_at = now() - interval '6 minutes', attempts = 4
where to_phone = '+8801711111111';
set local role service_role;
select is((select count(*)::int from public.claim_sms_batch(50)), 1, 'a row on its fifth attempt is still claimed');
reset role;
update public.sms_outbox set claimed_at = now() - interval '6 minutes' where to_phone = '+8801711111111';
set local role service_role;
select is((select count(*)::int from public.claim_sms_batch(50)), 0,
  'after five attempts a row is no longer claimed, lease or not');
reset role;
select is((select attempts from public.sms_outbox where to_phone = '+8801711111111'), 5, 'attempts stop at five');
select isnt((select body from public.sms_outbox where to_phone = '+8801711111111'), null,
  'the text is kept while the fifth try is still out');
set local role service_role;
select public.finish_sms((select id from c2), 'still down');
reset role;
select results_eq($$ select body is null, last_error, sent_at is null from public.sms_outbox
  where to_phone = '+8801711111111' $$, $$ values (true, 'still down'::text, true) $$,
  'the last failed try drops the text (and its link) and keeps the error');

select * from finish();
rollback;

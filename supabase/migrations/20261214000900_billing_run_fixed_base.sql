-- Two changes to the billing functions.
--
-- 1. The link's base address is no longer an argument. Any signed-in person can
--    make an organization and become its owner, so a caller-chosen address
--    would let them text any URL under RentStack's sender. The base now comes
--    only from the database setting app.bill_base_url, else
--    https://rentstack.example/b.
-- 2. Resending or revoking a bill closes its unsent messages: the older row
--    still carried the cut-off link and would have been retried (possibly to a
--    wrong number the owner just corrected). The text, and the link in it, is
--    dropped and the reason kept in last_error. Sent messages are untouched.

drop function public.run_billing(uuid, date, text);
drop function public.resend_bill(uuid, text);
drop function private.bill_base(text);

create function private.bill_base() returns text
language sql stable set search_path = ''
as $$
  select rtrim(coalesce(nullif(current_setting('app.bill_base_url', true), ''),
                        'https://rentstack.example/b'), '/');
$$;
revoke execute on function private.bill_base() from public, anon, authenticated;

create function public.run_billing(p_org uuid, p_period date)
returns table (tenancy_id uuid, bill_id uuid, queued boolean)
language plpgsql security definer set search_path = ''
as $$
declare
  v_t record;
  v_bill uuid;
  v_entry uuid;
  v_token text;
  v_total bigint;
begin
  if not coalesce(
       private.has_org_capability(p_org, 'finance.read')
       and private.has_org_capability(p_org, 'finance.write'), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_period is null or p_period <> date_trunc('month', p_period)::date then
    raise exception 'period must be the first day of a month' using errcode = '22023';
  end if;
  if p_period > (date_trunc('month', current_date) + interval '1 month')::date then
    raise exception 'period is too far ahead' using errcode = '22023';
  end if;

  for v_t in
    select t.id, t.phone, t.due_day
    from public.tenancies t
    where t.org_id = p_org
      and t.started_on < (p_period + interval '1 month')::date
      and (t.ended_on is null or t.ended_on >= p_period)
      and t.rent + t.service_charge > 0  -- nothing to bill, nothing to post
    order by t.id
  loop
    perform private.begin_posting(v_t.id);  -- locks the tenancy, re-checks rights

    select b.id into v_bill from public.bills b
    where b.tenancy_id = v_t.id and b.period = p_period;
    if found then
      tenancy_id := v_t.id; bill_id := v_bill; queued := false;
      return next;
      continue;
    end if;

    v_entry := public.post_charges(v_t.id, p_period);
    insert into public.bills (org_id, tenancy_id, period, due_date, charge_entry_id)
    values (p_org, v_t.id, p_period,
            (p_period + interval '1 month')::date + (v_t.due_day - 1), v_entry)
    returning id into v_bill;
    v_token := private.new_bill_link(p_org, v_bill);

    queued := false;
    if v_t.phone is not null then
      select s.total into v_total from public.bill_summaries s where s.bill_id = v_bill;
      insert into public.sms_outbox (org_id, bill_id, to_phone, body)
      values (p_org, v_bill, v_t.phone,
        private.bill_sms_body(p_period, v_total, private.bill_base() || '/' || v_token));
      queued := true;
    end if;
    tenancy_id := v_t.id; bill_id := v_bill;
    return next;
  end loop;
end $$;

create function public.resend_bill(p_bill uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_b public.bills;
  v_phone text;
  v_token text;
  v_total bigint;
begin
  select * into v_b from public.bills where id = p_bill;
  perform private.begin_posting(v_b.tenancy_id);  -- null when no such bill: refused

  update public.bill_links set revoked_at = now()
  where bill_id = p_bill and revoked_at is null;
  update public.sms_outbox set body = null, last_error = 'superseded'
  where bill_id = p_bill and sent_at is null and body is not null;
  v_token := private.new_bill_link(v_b.org_id, p_bill);

  select t.phone into v_phone from public.tenancies t where t.id = v_b.tenancy_id;
  if v_phone is not null then
    select s.total into v_total from public.bill_summaries s where s.bill_id = p_bill;
    insert into public.sms_outbox (org_id, bill_id, to_phone, body)
    values (v_b.org_id, p_bill, v_phone,
      private.bill_sms_body(v_b.period, v_total, private.bill_base() || '/' || v_token));
  end if;
end $$;

create or replace function public.revoke_bill_link(p_bill uuid) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_tenancy uuid;
begin
  select tenancy_id into v_tenancy from public.bills where id = p_bill;
  perform private.begin_posting(v_tenancy);
  update public.bill_links set revoked_at = now()
  where bill_id = p_bill and revoked_at is null;
  update public.sms_outbox set body = null, last_error = 'revoked'
  where bill_id = p_bill and sent_at is null and body is not null;
end $$;

revoke execute on function public.run_billing(uuid, date),
  public.resend_bill(uuid), public.revoke_bill_link(uuid) from public, anon;
grant execute on function public.run_billing(uuid, date),
  public.resend_bill(uuid), public.revoke_bill_link(uuid) to authenticated;

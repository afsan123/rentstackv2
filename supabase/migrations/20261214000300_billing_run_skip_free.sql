-- Tenancies with no rent and no service charge (a rent-free caretaker unit)
-- are not billable: post_charges refuses them, which would abort the whole
-- run. The run now leaves them out: no bill, no link, no SMS, not returned.
-- Also: the SMS amount is lakh-grouped (৳ 1,25,000).

create or replace function private.bill_sms_body(p_period date, p_total bigint, p_link text)
returns text
language sql immutable set search_path = ''
as $$
  select 'আপনার '
    || (array['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই',
              'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'])[extract(month from p_period)::int]
    || ' মাসের ভাড়ার বিল: ৳ '
    || case when p_total / 100 < 1000 then (p_total / 100)::text
       else regexp_replace(left((p_total / 100)::text, -3), '(\d)(?=(\d\d)+$)', '\1,', 'g')
            || ',' || right((p_total / 100)::text, 3) end
    || '। দেখুন: ' || p_link;
$$;

create or replace function public.run_billing(p_org uuid, p_period date, p_base_url text default null)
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
        private.bill_sms_body(p_period, v_total, private.bill_base(p_base_url) || '/' || v_token));
      queued := true;
    end if;
    tenancy_id := v_t.id; bill_id := v_bill;
    return next;
  end loop;
end $$;


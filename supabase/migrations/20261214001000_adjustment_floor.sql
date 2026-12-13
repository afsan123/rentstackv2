-- A discount can no longer take a month's total (its charge plus the
-- adjustments already posted, plus this one) below zero: that would show a
-- negative bill. Everything else in post_adjustment is as it was; the grants
-- are kept by create or replace.
create or replace function public.post_adjustment(
  p_tenancy uuid, p_period date, p_label text, p_amount bigint
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid := private.begin_posting(p_tenancy);
  v_id uuid;
  v_total bigint;
begin
  if p_amount is null or p_amount = 0 then
    raise exception 'amount must not be zero' using errcode = '22023';
  end if;
  if p_label is null or length(btrim(p_label)) = 0 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
  if not exists (select 1 from public.journal_entries
                 where tenancy_id = p_tenancy and kind = 'charge' and period = p_period) then
    raise exception 'no charge for that month' using errcode = '22023';
  end if;
  if p_amount < 0 then
    select coalesce(-sum(l.amount), 0) into v_total
    from public.journal_entries e
    join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
    where e.tenancy_id = p_tenancy and e.org_id = v_org and e.period = p_period
      and e.kind in ('charge', 'adjustment')
      and l.account in ('income_rent', 'income_service', 'income_adjustment');
    if v_total + p_amount < 0 then
      raise exception 'a discount cannot take the month below zero' using errcode = '22023';
    end if;
  end if;
  v_id := private.add_entry(v_org, p_tenancy, 'adjustment', p_period, current_date,
    btrim(p_label), null,
    jsonb_build_array(
      jsonb_build_object('account', 'receivable', 'amount', p_amount),
      jsonb_build_object('account', 'income_adjustment', 'amount', -p_amount)));
  perform private.rebalance(v_org, p_tenancy, current_date);
  return v_id;
end $$;

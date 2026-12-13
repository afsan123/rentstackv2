-- A claim now leases its rows for five minutes, so overlapping calls (or a
-- retry right after a crash) do not send the same message twice. Delivery is
-- at-least-once: if a sender dies after sending but before finish_sms, the
-- message can go out again once the lease runs out.
alter table public.sms_outbox add column claimed_at timestamptz;

create or replace function public.claim_sms_batch(p_limit int)
returns table (id uuid, org_id uuid, to_phone text, body text)
language sql security definer set search_path = ''
as $$
  with picked as (
    select o.id
    from public.sms_outbox o
    where o.body is not null and o.sent_at is null and o.attempts < 5
      and (o.claimed_at is null or o.claimed_at <= now() - interval '5 minutes')
    order by o.created_at, o.id
    limit greatest(coalesce(p_limit, 0), 0)
    for update skip locked
  )
  update public.sms_outbox o
  set attempts = o.attempts + 1, claimed_at = now()
  from picked
  where o.id = picked.id
  returning o.id, o.org_id, o.to_phone, o.body;
$$;

-- Success: sent, text dropped, bill stamped. Failure: error kept, lease
-- released so the next call retries. A row already sent is never changed.
create or replace function public.finish_sms(p_id uuid, p_error text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_bill uuid;
begin
  if p_error is null then
    update public.sms_outbox
    set sent_at = now(), body = null, last_error = null
    where id = p_id and sent_at is null
    returning bill_id into v_bill;
    update public.bills set sent_at = coalesce(sent_at, now()) where id = v_bill;
  else
    update public.sms_outbox set last_error = p_error, claimed_at = null
    where id = p_id and sent_at is null;
  end if;
end $$;

revoke execute on function public.claim_sms_batch(int), public.finish_sms(uuid, text)
  from public, anon, authenticated;
grant execute on function public.claim_sms_batch(int), public.finish_sms(uuid, text)
  to service_role;

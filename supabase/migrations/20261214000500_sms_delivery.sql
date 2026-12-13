-- Sending queued SMS. Only the service role (the deliver-sms edge function)
-- may call these; the outbox itself stays unreadable to everyone else.

-- Takes up to p_limit unsent messages, oldest first, and counts a try on each.
-- A row another claim holds is skipped, so two senders never take the same
-- message. A message is tried at most five times.
create function public.claim_sms_batch(p_limit int)
returns table (id uuid, org_id uuid, to_phone text, body text)
language sql security definer set search_path = ''
as $$
  with picked as (
    select o.id
    from public.sms_outbox o
    where o.body is not null and o.sent_at is null and o.attempts < 5
    order by o.created_at, o.id
    limit greatest(coalesce(p_limit, 0), 0)
    for update skip locked
  )
  update public.sms_outbox o
  set attempts = o.attempts + 1
  from picked
  where o.id = picked.id
  returning o.id, o.org_id, o.to_phone, o.body;
$$;

-- Records the outcome of one send. Success: sent, text dropped, bill stamped.
-- Failure: the error is kept and the text stays for the next try.
create function public.finish_sms(p_id uuid, p_error text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_bill uuid;
begin
  if p_error is null then
    update public.sms_outbox
    set sent_at = now(), body = null, last_error = null
    where id = p_id
    returning bill_id into v_bill;
    update public.bills set sent_at = coalesce(sent_at, now()) where id = v_bill;
  else
    update public.sms_outbox set last_error = p_error where id = p_id;
  end if;
end $$;

revoke execute on function public.claim_sms_batch(int), public.finish_sms(uuid, text)
  from public, anon, authenticated;
grant execute on function public.claim_sms_batch(int), public.finish_sms(uuid, text)
  to service_role;

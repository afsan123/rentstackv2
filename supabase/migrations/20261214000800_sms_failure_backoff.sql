-- A failed send now keeps its lease: the five minutes are the wait before the
-- next try. Before, a failure released the row at once, so a short outage used
-- up all five tries in five quick calls. When the fifth try fails the message
-- is closed: the text (and the plain link in it) is dropped, the error stays.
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
    update public.sms_outbox
    set last_error = p_error,
        body = case when attempts >= 5 then null else body end
    where id = p_id and sent_at is null;
  end if;
end $$;

revoke execute on function public.finish_sms(uuid, text) from public, anon, authenticated;
grant execute on function public.finish_sms(uuid, text) to service_role;

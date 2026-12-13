-- A signed-in owner, manager or tenant fetches one receipt for the PDF
-- function. Same columns as get_receipt_by_token plus whether it is void (the
-- owner sees a void receipt, stamped; the link never shows one). Anyone who
-- may not read the receipt, and an unknown id, gets no rows, the same way.
create function public.get_receipt(p_receipt uuid)
returns table (
  number text, unit text, building text, amount bigint, paid_on date,
  channel text, trx_id text, remaining bigint, voided boolean
)
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_r public.receipts;
begin
  select * into v_r from public.receipts where id = p_receipt;
  if not found then return; end if;
  if not coalesce(private.has_org_capability(v_r.org_id, 'finance.read'), false)
     and not coalesce(private.is_tenant_of_tenancy(v_r.tenancy_id), false) then
    return;
  end if;
  return query
  select v_r.number, u.code, p.name, v_r.amount, v_r.paid_on, v_r.channel, v_r.trx_id,
    coalesce((select s.owed from public.bill_summaries s where s.bill_id = v_r.bill_id), 0)::bigint,
    v_r.voided_at is not null
  from public.tenancies t
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  join public.properties p on p.id = u.property_id and p.org_id = u.org_id
  where t.id = v_r.tenancy_id and t.org_id = v_r.org_id;
end $$;
revoke execute on function public.get_receipt(uuid) from public, anon;
grant execute on function public.get_receipt(uuid) to authenticated;

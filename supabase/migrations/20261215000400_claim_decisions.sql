-- The owner decides a claim. Confirming posts the payment through
-- post_payment (ref 'claim:<id>', so a repeat posts once) and issues the
-- receipt in the same transaction. Rejecting needs a reason the tenant can
-- see. record_cash is the owner's or caretaker's own entry of cash taken at
-- the door: an owner or manager's entry is confirmed at once; a caretaker's
-- waits for the owner, because no receipt exists before the owner confirms.
-- It takes a client-made key, so a retry after a lost reply returns the same
-- claim.

create function private.issue_receipt(p_claim public.payment_claims, p_on date)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
  v_seq int := private.next_receipt_seq(p_claim.org_id);
begin
  insert into public.receipts
    (id, org_id, claim_id, bill_id, tenancy_id, seq, number, amount, channel, trx_id, paid_on)
  values (v_id, p_claim.org_id, p_claim.id, p_claim.bill_id, p_claim.tenancy_id, v_seq,
          'R-' || lpad(v_seq::text, 6, '0'), p_claim.amount, p_claim.channel, p_claim.trx_id, p_on);
  return v_id;
end $$;
revoke execute on function private.issue_receipt(public.payment_claims, date)
  from public, anon, authenticated;

-- Shared by confirm_claim and record_cash. The caller has already been checked.
create function private.confirm_claim_row(p_claim_id uuid) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_c public.payment_claims;
  v_receipt uuid;
begin
  select * into v_c from public.payment_claims where id = p_claim_id for update;
  if v_c.state = 'confirmed' then
    select id into v_receipt from public.receipts where claim_id = v_c.id;
    return v_receipt;
  end if;
  if v_c.state = 'rejected' then
    raise exception 'claim_rejected' using errcode = '22023';
  end if;

  perform public.post_payment(v_c.tenancy_id, v_c.amount, 'claim:' || v_c.id::text, current_date);
  update public.payment_claims
  set state = 'confirmed', decided_at = now(), decided_by = (select auth.uid())
  where id = v_c.id;
  return private.issue_receipt(v_c, current_date);
end $$;
revoke execute on function private.confirm_claim_row(uuid) from public, anon, authenticated;

create function public.confirm_claim(p_claim uuid) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid;
begin
  select org_id into v_org from public.payment_claims where id = p_claim;
  if not coalesce(
       private.has_org_capability(v_org, 'finance.read')
       and private.has_org_capability(v_org, 'finance.write'), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  return private.confirm_claim_row(p_claim);
end $$;

create function public.reject_claim(p_claim uuid, p_reason text) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_c public.payment_claims;
begin
  select * into v_c from public.payment_claims where id = p_claim for update;
  if not coalesce(
       private.has_org_capability(v_c.org_id, 'finance.read')
       and private.has_org_capability(v_c.org_id, 'finance.write'), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_reason is null or length(btrim(p_reason)) = 0 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
  if v_c.state <> 'submitted' then
    raise exception 'claim_decided' using errcode = '22023';
  end if;
  update public.payment_claims
  set state = 'rejected', reject_reason = btrim(p_reason),
      decided_at = now(), decided_by = (select auth.uid())
  where id = p_claim;
end $$;

create function public.record_cash(
  p_bill uuid, p_amount bigint, p_collected_by text, p_idem uuid
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_bill public.bills;
  v_property uuid;
  v_id uuid;
  v_who text := nullif(btrim(coalesce(p_collected_by, '')), '');
begin
  select * into v_bill from public.bills where id = p_bill;
  if found then
    select u.property_id into v_property
    from public.tenancies t join public.units u on u.id = t.unit_id and u.org_id = t.org_id
    where t.id = v_bill.tenancy_id and t.org_id = v_bill.org_id;
  end if;
  -- Unknown bill and no permission look the same.
  if not found or not coalesce(
       private.has_property_perm(v_property, 'finance.write'), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_idem is null or p_amount is null or p_amount <= 0 or v_who is null then
    raise exception 'invalid_claim' using errcode = '22023';
  end if;

  select id into v_id from public.payment_claims
  where org_id = v_bill.org_id and idem_key = p_idem;
  if not found then
    v_id := gen_random_uuid();
    insert into public.payment_claims
      (id, org_id, bill_id, tenancy_id, channel, amount, paid_to, source, idem_key)
    values (v_id, v_bill.org_id, v_bill.id, v_bill.tenancy_id, 'cash', p_amount,
            v_who, 'owner_cash', p_idem);
  end if;

  if coalesce(private.has_org_capability(v_bill.org_id, 'finance.read'), false) then
    perform private.confirm_claim_row(v_id);
  end if;
  return v_id;
end $$;

revoke execute on function public.confirm_claim(uuid), public.reject_claim(uuid, text),
  public.record_cash(uuid, bigint, text, uuid) from public, anon;
grant execute on function public.confirm_claim(uuid), public.reject_claim(uuid, text),
  public.record_cash(uuid, bigint, text, uuid) to authenticated;

-- Payment claims. A tenant says "I paid" from the bill page; nothing reaches
-- the books until the owner confirms (confirm_claim, next migration). A claim
-- is never edited into something else: it is submitted, then confirmed or
-- rejected.
--
-- The TrxID rule lives here, not in the app: one organization cannot have two
-- live claims with the same normalised TrxID on the same channel. A rejected
-- claim frees its TrxID, so a tenant can correct and resubmit.

create table public.payment_claims (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  bill_id uuid not null,
  tenancy_id uuid not null,
  channel text not null check (channel in ('bkash', 'nagad', 'rocket', 'bank', 'cash')),
  amount bigint not null check (amount > 0),
  trx_id text check (trx_id is null or length(btrim(trx_id)) > 0),
  -- Upper case with no spaces: "bk 123x" and "BK123X" are the same payment.
  trx_norm text generated always as
    (upper(regexp_replace(trx_id, '\s', '', 'g'))) stored,
  paid_to text,
  source text not null default 'tenant' check (source in ('tenant', 'owner_cash')),
  state text not null default 'submitted' check (state in ('submitted', 'confirmed', 'rejected')),
  reject_reason text,
  -- Client-made key so a replayed owner or caretaker entry posts once.
  idem_key uuid,
  submitted_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by uuid,
  foreign key (bill_id, org_id) references public.bills (id, org_id) on delete restrict,
  foreign key (tenancy_id, org_id) references public.tenancies (id, org_id) on delete restrict,
  unique (id, org_id),
  check (channel = 'cash' or trx_id is not null or source = 'owner_cash' or channel = 'bank'),
  check ((state = 'rejected') = (reject_reason is not null))
);
create index payment_claims_org_idx on public.payment_claims (org_id);
create index payment_claims_bill_idx on public.payment_claims (bill_id, org_id);
create index payment_claims_tenancy_idx on public.payment_claims (tenancy_id, org_id);
create unique index payment_claims_trx_unique
  on public.payment_claims (org_id, channel, trx_norm)
  where trx_norm is not null and state <> 'rejected';
create unique index payment_claims_one_pending_per_bill
  on public.payment_claims (bill_id)
  where state = 'submitted' and source = 'tenant';
create unique index payment_claims_idem_unique
  on public.payment_claims (org_id, idem_key) where idem_key is not null;

alter table public.payment_claims enable row level security;
revoke all on public.payment_claims from anon, authenticated;
grant select on public.payment_claims to authenticated;

-- Owners and managers, and the tenant of that tenancy. Writes: functions only.
create policy payment_claims_select on public.payment_claims
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read'))
         or (select private.is_tenant_of_tenancy(tenancy_id)));

-- The checks and the insert behind every tenant claim, whether it comes from
-- the bill link or from a signed-in tenant. Errors the page can show:
-- duplicate_trx, nothing_owed, amount_exceeds_owed, claim_pending,
-- invalid_claim.
create function private.create_tenant_claim(
  p_bill public.bills, p_channel text, p_amount bigint, p_trx_id text, p_paid_to text
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_owed bigint;
  v_trx text := nullif(btrim(coalesce(p_trx_id, '')), '');
  v_to text := nullif(btrim(coalesce(p_paid_to, '')), '');
  v_id uuid := gen_random_uuid();
begin
  if p_channel is null or p_channel not in ('bkash', 'nagad', 'rocket', 'bank', 'cash')
     or p_amount is null or p_amount <= 0
     or (p_channel in ('bkash', 'nagad', 'rocket') and v_trx is null)
     or (p_channel = 'cash' and v_to is null) then
    raise exception 'invalid_claim' using errcode = '22023';
  end if;
  if p_channel = 'cash' then v_trx := null; end if;

  -- One claim at a time per bill; lock the bill row so two submits queue up.
  perform 1 from public.bills where id = p_bill.id for update;
  select s.owed into v_owed from public.bill_summaries s where s.bill_id = p_bill.id;
  if coalesce(v_owed, 0) <= 0 then
    raise exception 'nothing_owed' using errcode = '22023';
  end if;
  if p_amount > v_owed then
    raise exception 'amount_exceeds_owed' using errcode = '22023';
  end if;
  if exists (select 1 from public.payment_claims c
             where c.bill_id = p_bill.id and c.state = 'submitted' and c.source = 'tenant') then
    raise exception 'claim_pending' using errcode = '23505';
  end if;

  begin
    insert into public.payment_claims
      (id, org_id, bill_id, tenancy_id, channel, amount, trx_id, paid_to, source)
    values (v_id, p_bill.org_id, p_bill.id, p_bill.tenancy_id, p_channel, p_amount,
            v_trx, v_to, 'tenant');
  exception when unique_violation then
    raise exception 'duplicate_trx' using errcode = '23505';
  end;
  return v_id;
end $$;
revoke execute on function private.create_tenant_claim(public.bills, text, bigint, text, text)
  from public, anon, authenticated;

-- The tenant page submits a claim from the bill link, without signing in.
-- Same token rules as get_bill_by_token; every unusable token raises the same
-- 'not_found'.
create function public.submit_payment_claim(
  p_token text, p_channel text, p_amount bigint, p_trx_id text, p_paid_to text
) returns uuid
language plpgsql volatile security definer set search_path = ''
as $$
declare
  v_link public.bill_links;
  v_bill public.bills;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{64}$' then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  select * into v_link from public.bill_links l
  where l.token_hash = extensions.digest(p_token, 'sha256')
    and l.revoked_at is null and l.expires_at > now();
  if not found then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  select * into v_bill from public.bills b
  where b.id = v_link.bill_id and b.org_id = v_link.org_id;
  if not found then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  return private.create_tenant_claim(v_bill, p_channel, p_amount, p_trx_id, p_paid_to);
end $$;
revoke execute on function public.submit_payment_claim(text, text, bigint, text, text) from public;
grant execute on function public.submit_payment_claim(text, text, bigint, text, text)
  to anon, authenticated;

-- The same for a signed-in tenant, from the app. Only the tenant of the bill's
-- tenancy; anyone else (and an unknown bill) gets the same 'not_found'.
create function public.submit_my_claim(
  p_bill uuid, p_channel text, p_amount bigint, p_trx_id text, p_paid_to text
) returns uuid
language plpgsql volatile security definer set search_path = ''
as $$
declare
  v_bill public.bills;
begin
  select * into v_bill from public.bills where id = p_bill;
  if not found or not coalesce(private.is_tenant_of_tenancy(v_bill.tenancy_id), false) then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
  return private.create_tenant_claim(v_bill, p_channel, p_amount, p_trx_id, p_paid_to);
end $$;
revoke execute on function public.submit_my_claim(uuid, text, bigint, text, text) from public, anon;
grant execute on function public.submit_my_claim(uuid, text, bigint, text, text) to authenticated;

-- has_pending_claim is now real: a submitted claim waits on this bill.
create or replace function public.get_bill_by_token(p_token text)
returns table (
  token text, unit text, building text, period date, due_date date,
  items jsonb, total bigint, owed bigint, channels jsonb, has_pending_claim boolean
)
language plpgsql volatile security definer set search_path = ''
as $$
declare
  v_link public.bill_links;
  v_bill public.bills;
  v_items jsonb;
begin
  if p_token is null or p_token !~ '^[0-9a-f]{64}$' then
    return;
  end if;

  select * into v_link from public.bill_links l
  where l.token_hash = extensions.digest(p_token, 'sha256')
    and l.revoked_at is null and l.expires_at > now();
  if not found then
    return;
  end if;

  select * into v_bill from public.bills b
  where b.id = v_link.bill_id and b.org_id = v_link.org_id;
  if not found then
    return;
  end if;

  if v_link.opened_at is null then
    update public.bill_links set opened_at = now()
    where id = v_link.id and opened_at is null;
  end if;

  select coalesce(jsonb_agg(jsonb_build_object('kind', x.kind, 'amount', x.amount, 'note', x.note)
                            order by x.ord, x.posted_at, x.id), '[]'::jsonb)
  into v_items
  from (
    select e.id, e.posted_at,
      case l.account when 'income_rent' then 1 when 'income_service' then 2 else 3 end as ord,
      case l.account when 'income_rent' then 'rent'
                     when 'income_service' then 'serviceCharge'
                     else 'adjustment' end as kind,
      (-l.amount)::bigint as amount,
      case when l.account = 'income_adjustment' then e.memo end as note
    from public.journal_entries e
    join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
    where e.tenancy_id = v_bill.tenancy_id and e.org_id = v_bill.org_id
      and e.period = v_bill.period and e.kind in ('charge', 'adjustment')
      and l.account in ('income_rent', 'income_service', 'income_adjustment')
  ) x;

  return query
  select p_token, u.code, p.name, v_bill.period, v_bill.due_date, v_items,
    coalesce((select sum((i ->> 'amount')::bigint) from jsonb_array_elements(v_items) i), 0)::bigint,
    coalesce((select s.owed from public.bill_summaries s where s.bill_id = v_bill.id), 0)::bigint,
    coalesce((select jsonb_agg(jsonb_build_object('channel', c.channel, 'account', c.account)
                               order by case c.channel when 'bkash' then 1 when 'nagad' then 2
                                                       when 'rocket' then 3 else 4 end)
              from public.payment_channels c where c.org_id = v_bill.org_id), '[]'::jsonb),
    exists (select 1 from public.payment_claims c
            where c.bill_id = v_bill.id and c.org_id = v_bill.org_id and c.state = 'submitted')
  from public.tenancies t
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  join public.properties p on p.id = u.property_id and p.org_id = u.org_id
  where t.id = v_bill.tenancy_id and t.org_id = v_bill.org_id;
end $$;
revoke execute on function public.get_bill_by_token(text) from public;
grant execute on function public.get_bill_by_token(text) to anon, authenticated;

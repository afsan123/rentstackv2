-- Receipts. A receipt exists only for a confirmed claim: nothing here is
-- written by the app; confirm_claim (next migration) issues it. Numbers run
-- 1, 2, 3 ... per organization with no gaps: the counter row is locked by the
-- update that takes the next number, so two confirmations queue up.
--
-- A tenant reads their own receipts (same check as the ledger) and, from the
-- bill link, the receipts of that bill through get_receipt_by_token.

create table public.receipt_counters (
  org_id uuid primary key references public.organizations (id) on delete cascade,
  last_number int not null default 0 check (last_number >= 0)
);

create table public.receipts (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  claim_id uuid not null,
  bill_id uuid not null,
  tenancy_id uuid not null,
  seq int not null check (seq > 0),
  number text not null,
  amount bigint not null check (amount > 0),
  channel text not null check (channel in ('bkash', 'nagad', 'rocket', 'bank', 'cash')),
  trx_id text,
  paid_on date not null,
  issued_at timestamptz not null default now(),
  -- A receipt is never deleted. A wrong payment is reversed (a new ledger
  -- entry) and its receipt is marked void.
  voided_at timestamptz,
  void_reason text,
  unique (id, org_id),
  unique (org_id, seq),
  unique (claim_id),
  foreign key (claim_id, org_id) references public.payment_claims (id, org_id) on delete restrict,
  foreign key (bill_id, org_id) references public.bills (id, org_id) on delete restrict,
  foreign key (tenancy_id, org_id) references public.tenancies (id, org_id) on delete restrict,
  check ((voided_at is null) = (void_reason is null))
);
create index receipts_org_idx on public.receipts (org_id);
create index receipts_bill_idx on public.receipts (bill_id, org_id);
create index receipts_tenancy_idx on public.receipts (tenancy_id, org_id);

alter table public.receipt_counters enable row level security;
alter table public.receipts enable row level security;
revoke all on public.receipt_counters, public.receipts from anon, authenticated;
grant select on public.receipts to authenticated;

-- Nobody reads the counter; only functions move it.
create policy receipt_counters_none on public.receipt_counters
  for select to authenticated using (false);
create policy receipts_select on public.receipts
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read'))
         or (select private.is_tenant_of_tenancy(tenancy_id)));

-- Next receipt number for the organization. Called by private.issue_receipt.
create function private.next_receipt_seq(p_org uuid) returns int
language plpgsql security definer set search_path = ''
as $$
declare v int;
begin
  insert into public.receipt_counters (org_id, last_number) values (p_org, 0)
  on conflict (org_id) do nothing;
  update public.receipt_counters set last_number = last_number + 1
  where org_id = p_org returning last_number into v;
  return v;
end $$;
revoke execute on function private.next_receipt_seq(uuid) from public, anon, authenticated;

-- The tenant page shows the receipts of a bill from its link, without signing
-- in. Same token rules as get_bill_by_token; an unusable token returns no
-- rows. Voided receipts are not shown. remaining is what is still owed on the
-- bill now (negative reads as an advance). Newest first.
create function public.get_receipt_by_token(p_token text)
returns table (
  number text, unit text, building text, amount bigint, paid_on date,
  channel text, trx_id text, remaining bigint
)
language plpgsql stable security definer set search_path = ''
as $$
declare
  v_link public.bill_links;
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

  return query
  select r.number, u.code, p.name, r.amount, r.paid_on, r.channel, r.trx_id,
    coalesce((select s.owed from public.bill_summaries s where s.bill_id = r.bill_id), 0)::bigint
  from public.receipts r
  join public.bills b on b.id = r.bill_id and b.org_id = r.org_id
  join public.tenancies t on t.id = r.tenancy_id and t.org_id = r.org_id
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  join public.properties p on p.id = u.property_id and p.org_id = u.org_id
  where r.bill_id = v_link.bill_id and r.org_id = v_link.org_id and r.voided_at is null
  order by r.seq desc;
end $$;
revoke execute on function public.get_receipt_by_token(text) from public;
grant execute on function public.get_receipt_by_token(text) to anon, authenticated;

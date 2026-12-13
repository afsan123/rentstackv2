-- Phase 5: Payment claims, receipts, issues, and supporting RPCs.

create sequence if not exists public.receipt_seq start 1;

create table public.payment_claims (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  bill_id uuid not null,
  channel text not null check (channel in ('bkash', 'nagad', 'rocket', 'bank', 'cash')),
  amount bigint not null check (amount > 0),
  trx_id text check (trx_id is null or length(btrim(trx_id)) > 0),
  paid_to text check (paid_to is null or length(btrim(paid_to)) > 0),
  submitted_by uuid references auth.users (id) on delete set null,
  submitted_at timestamptz not null default now(),
  state text not null default 'submitted' check (state in ('submitted', 'confirmed', 'rejected')),
  reject_reason text,
  decided_by uuid references auth.users (id) on delete set null,
  decided_at timestamptz,
  unique (id, org_id),
  foreign key (bill_id, org_id) references public.bills (id, org_id) on delete restrict
);
create index payment_claims_org_idx on public.payment_claims (org_id);
create index payment_claims_bill_idx on public.payment_claims (bill_id, org_id);
create index payment_claims_submitted_by_idx on public.payment_claims (submitted_by);
create unique index payment_claims_trx_id_idx
  on public.payment_claims (org_id, lower(btrim(trx_id)))
  where trx_id is not null and state <> 'rejected';

create table public.receipts (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  number text not null unique,
  bill_id uuid not null,
  claim_id uuid not null,
  amount bigint not null check (amount > 0),
  paid_on timestamptz not null default now(),
  channel text not null check (channel in ('bkash', 'nagad', 'rocket', 'bank', 'cash')),
  trx_id text,
  remaining bigint not null,
  created_at timestamptz not null default now(),
  unique (claim_id, org_id),
  foreign key (bill_id, org_id) references public.bills (id, org_id) on delete restrict,
  foreign key (claim_id, org_id) references public.payment_claims (id, org_id) on delete restrict
);
create index receipts_org_idx on public.receipts (org_id);
create index receipts_bill_idx on public.receipts (bill_id, org_id);

create table public.issues (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  unit_id uuid not null,
  category text not null check (category in ('water', 'electricity', 'gas', 'lift', 'other')),
  note text,
  photo_path text,
  reported_by uuid references auth.users (id) on delete set null,
  reported_at timestamptz not null default now(),
  state text not null default 'reported'
    check (state in ('reported', 'assigned', 'in_progress', 'done', 'closed')),
  unique (id, org_id),
  foreign key (unit_id, org_id) references public.units (id, org_id) on delete cascade
);
create index issues_org_idx on public.issues (org_id);
create index issues_unit_idx on public.issues (unit_id, org_id);
create index issues_reported_by_idx on public.issues (reported_by);

alter table public.payment_claims enable row level security;
alter table public.receipts enable row level security;
alter table public.issues enable row level security;

revoke all on public.payment_claims, public.receipts, public.issues from anon, authenticated;
grant select on public.payment_claims, public.receipts, public.issues to authenticated;

create policy payment_claims_select on public.payment_claims
  for select to authenticated
  using (
    (select private.has_org_capability(org_id, 'finance.read'))
    or submitted_by = (select auth.uid())
    or exists (
      select 1 from public.bills b
      where b.id = bill_id and b.org_id = payment_claims.org_id
        and (select private.is_tenant_of_tenancy(b.tenancy_id))
    )
  );

create policy receipts_select on public.receipts
  for select to authenticated
  using (
    (select private.has_org_capability(org_id, 'finance.read'))
    or exists (
      select 1 from public.bills b
      where b.id = bill_id and b.org_id = receipts.org_id
        and (select private.is_tenant_of_tenancy(b.tenancy_id))
    )
  );

create policy issues_select on public.issues
  for select to authenticated
  using (
    exists (
      select 1 from public.units u
      where u.id = unit_id and u.org_id = issues.org_id
        and (
          (select private.has_property_perm(u.property_id, 'ops.task'))
          or (select private.has_property_perm(u.property_id, 'finance.read'))
          or (select private.is_tenant_of_unit(u.id))
        )
    )
  );

-- Allow signed-in org tenants to read payment channels for their org.
drop policy payment_channels_select on public.payment_channels;
create policy payment_channels_select on public.payment_channels
  for select to authenticated
  using (
    (select private.has_org_capability(org_id, 'finance.read'))
    or (select private.is_tenant_in_org(org_id))
  );

create function public.delete_payment_channel(p_org uuid, p_channel text)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if not coalesce(private.has_org_role(p_org, array['owner']::public.org_role[]), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  delete from public.payment_channels where org_id = p_org and channel = p_channel;
end $$;
revoke execute on function public.delete_payment_channel(uuid, text) from public, anon;
grant execute on function public.delete_payment_channel(uuid, text) to authenticated;

-- Submit a payment claim (tenant of the bill, or org finance.write).
create function public.submit_claim(
  p_bill uuid,
  p_channel text,
  p_amount bigint,
  p_trx_id text default null,
  p_paid_to text default null
) returns public.payment_claims
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_bill public.bills;
  v_trx text := nullif(btrim(p_trx_id), '');
  v_paid_to text := nullif(btrim(p_paid_to), '');
  v_claim public.payment_claims;
begin
  if v_uid is null then
    raise exception 'Sign in first' using errcode = '28000';
  end if;
  select * into v_bill from public.bills where id = p_bill;
  if not found then
    raise exception 'bill not found' using errcode = '42501';
  end if;
  if not coalesce(
    private.is_tenant_of_tenancy(v_bill.tenancy_id)
    or private.has_org_capability(v_bill.org_id, 'finance.write'),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'amount must be positive' using errcode = '22023';
  end if;
  if v_trx is not null and exists (
    select 1 from public.payment_claims c
    where c.org_id = v_bill.org_id
      and lower(btrim(c.trx_id)) = lower(v_trx)
      and c.state <> 'rejected'
  ) then
    raise exception 'duplicate_trx:%', v_trx using errcode = '23505';
  end if;

  insert into public.payment_claims (org_id, bill_id, channel, amount, trx_id, paid_to, submitted_by)
  values (v_bill.org_id, v_bill.id, p_channel, p_amount, v_trx, v_paid_to, v_uid)
  returning * into v_claim;
  return v_claim;
end $$;
revoke execute on function public.submit_claim(uuid, text, bigint, text, text) from public, anon;
grant execute on function public.submit_claim(uuid, text, bigint, text, text) to authenticated;

-- Caretaker / manager / owner records cash collected; still requires owner confirmation.
create function public.record_cash(
  p_bill uuid,
  p_amount bigint,
  p_collected_by text
) returns public.payment_claims
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_bill public.bills;
  v_prop uuid;
  v_claim public.payment_claims;
begin
  if v_uid is null then
    raise exception 'Sign in first' using errcode = '28000';
  end if;
  select b.* into v_bill from public.bills b where b.id = p_bill;
  if not found then
    raise exception 'bill not found' using errcode = '42501';
  end if;
  select u.property_id into v_prop
  from public.tenancies t
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  where t.id = v_bill.tenancy_id and t.org_id = v_bill.org_id;

  if not coalesce(
    private.has_org_capability(v_bill.org_id, 'finance.write')
    and (
      private.has_org_capability(v_bill.org_id, 'finance.read')
      or private.has_property_perm(v_prop, 'ops.task')
    ),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_amount is null or p_amount <= 0 then
    raise exception 'amount must be positive' using errcode = '22023';
  end if;

  insert into public.payment_claims (org_id, bill_id, channel, amount, paid_to, submitted_by)
  values (v_bill.org_id, v_bill.id, 'cash', p_amount, nullif(btrim(p_collected_by), ''), v_uid)
  returning * into v_claim;
  return v_claim;
end $$;
revoke execute on function public.record_cash(uuid, bigint, text) from public, anon;
grant execute on function public.record_cash(uuid, bigint, text) to authenticated;

-- Owner / manager confirms a claim: posts payment to the ledger and creates a receipt.
-- Idempotent: calling twice returns the same receipt.
create function public.confirm_claim(p_claim uuid)
returns public.receipts
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_claim public.payment_claims;
  v_bill public.bills;
  v_existing public.receipts;
  v_owed bigint;
  v_advance bigint;
  v_remaining bigint;
  v_num text;
  v_receipt public.receipts;
begin
  select * into v_claim from public.payment_claims where id = p_claim for update;
  if not found then
    raise exception 'claim not found' using errcode = '42501';
  end if;
  if not coalesce(
    private.has_org_capability(v_claim.org_id, 'finance.read')
    and private.has_org_capability(v_claim.org_id, 'finance.write'),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  select * into v_existing from public.receipts where claim_id = p_claim;
  if found then
    return v_existing;
  end if;
  if v_claim.state = 'rejected' then
    raise exception 'claim already rejected' using errcode = '22023';
  end if;

  select * into v_bill from public.bills where id = v_claim.bill_id;
  perform public.post_payment(v_bill.tenancy_id, v_claim.amount, 'claim:' || v_claim.id::text);

  select coalesce(tb.owed, 0), coalesce(tb.advance, 0)
  into v_owed, v_advance
  from public.tenancy_balances tb
  where tb.tenancy_id = v_bill.tenancy_id and tb.org_id = v_bill.org_id;

  v_remaining := coalesce(v_owed, 0) - coalesce(v_advance, 0);
  v_num := 'RS-' || extract(year from now())::int::text || '-' ||
           lpad(nextval('public.receipt_seq')::text, 4, '0');

  update public.payment_claims
  set state = 'confirmed', decided_by = v_uid, decided_at = now()
  where id = v_claim.id;

  insert into public.receipts (org_id, number, bill_id, claim_id, amount, paid_on, channel, trx_id, remaining)
  values (v_claim.org_id, v_num, v_claim.bill_id, v_claim.id, v_claim.amount, now(), v_claim.channel, v_claim.trx_id, v_remaining)
  returning * into v_receipt;

  return v_receipt;
end $$;
revoke execute on function public.confirm_claim(uuid) from public, anon;
grant execute on function public.confirm_claim(uuid) to authenticated;

-- Owner / manager rejects a submitted claim.
create function public.reject_claim(p_claim uuid, p_reason text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_claim public.payment_claims;
begin
  select * into v_claim from public.payment_claims where id = p_claim for update;
  if not found then
    raise exception 'claim not found' using errcode = '42501';
  end if;
  if not coalesce(
    private.has_org_capability(v_claim.org_id, 'finance.read')
    and private.has_org_capability(v_claim.org_id, 'finance.write'),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if v_claim.state <> 'submitted' then
    raise exception 'claim already decided' using errcode = '22023';
  end if;

  update public.payment_claims
  set state = 'rejected',
      reject_reason = nullif(btrim(p_reason), ''),
      decided_by = v_uid,
      decided_at = now()
  where id = v_claim.id;
end $$;
revoke execute on function public.reject_claim(uuid, text) from public, anon;
grant execute on function public.reject_claim(uuid, text) to authenticated;

-- Report an issue on a unit (tenant of that unit, or scoped staff/manager/owner).
create function public.report_issue(
  p_unit uuid,
  p_category text,
  p_note text default null,
  p_photo_path text default null
) returns public.issues
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_unit public.units;
  v_issue public.issues;
begin
  if v_uid is null then
    raise exception 'Sign in first' using errcode = '28000';
  end if;
  select * into v_unit from public.units where id = p_unit;
  if not found then
    raise exception 'unit not found' using errcode = '42501';
  end if;
  if not coalesce(
    private.is_tenant_of_unit(v_unit.id)
    or private.has_property_perm(v_unit.property_id, 'ops.task')
    or private.has_property_perm(v_unit.property_id, 'property.write'),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  insert into public.issues (org_id, unit_id, category, note, photo_path, reported_by)
  values (v_unit.org_id, v_unit.id, p_category, nullif(btrim(p_note), ''), nullif(btrim(p_photo_path), ''), v_uid)
  returning * into v_issue;
  return v_issue;
end $$;
revoke execute on function public.report_issue(uuid, text, text, text) from public, anon;
grant execute on function public.report_issue(uuid, text, text, text) to authenticated;

-- Advance an issue state (scoped staff, manager, or owner).
create function public.advance_issue(p_issue uuid, p_state text)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_issue public.issues;
  v_prop uuid;
begin
  select * into v_issue from public.issues where id = p_issue;
  if not found then
    raise exception 'issue not found' using errcode = '42501';
  end if;
  select u.property_id into v_prop from public.units u where u.id = v_issue.unit_id;
  if not coalesce(
    private.has_property_perm(v_prop, 'ops.task')
    or private.has_property_perm(v_prop, 'property.write'),
    false
  ) then
    raise exception 'not allowed' using errcode = '42501';
  end if;

  update public.issues set state = p_state where id = v_issue.id;
end $$;
revoke execute on function public.advance_issue(uuid, text) from public, anon;
grant execute on function public.advance_issue(uuid, text) to authenticated;

-- Org members list for owners (org.manage).
create function public.list_org_members(p_org uuid)
returns table (
  user_id uuid,
  role public.org_role,
  display_name text,
  phone text,
  email text,
  created_at timestamptz
)
language sql stable security definer set search_path = ''
as $$
  select m.user_id, m.role, p.display_name, u.phone, u.email, m.created_at
  from public.memberships m
  join auth.users u on u.id = m.user_id
  left join public.profiles p on p.user_id = m.user_id
  where m.org_id = p_org
    and (select private.has_org_capability(p_org, 'org.manage'))
  order by m.created_at asc;
$$;
revoke execute on function public.list_org_members(uuid) from public, anon;
grant execute on function public.list_org_members(uuid) to authenticated;

-- Caretaker-safe view of unpaid bills for cash collection (no PII beyond tenant_name).
create function public.staff_collectible_bills(p_org uuid)
returns table (
  bill_id uuid,
  tenancy_id uuid,
  unit_id uuid,
  tenant_name text,
  period date,
  due_date date,
  total bigint,
  paid bigint
)
language sql stable security definer set search_path = ''
as $$
  select bs.bill_id, bs.tenancy_id, t.unit_id, t.tenant_name,
         bs.period, bs.due_date, bs.total, bs.paid
  from public.bill_summaries bs
  join public.tenancies t on t.id = bs.tenancy_id and t.org_id = bs.org_id
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  where bs.org_id = p_org
    and bs.owed > 0
    and (select private.has_org_capability(p_org, 'finance.write'))
    and (select private.has_property_perm(u.property_id, 'ops.task'))
  order by bs.period asc, u.code asc;
$$;
revoke execute on function public.staff_collectible_bills(uuid) from public, anon;
grant execute on function public.staff_collectible_bills(uuid) to authenticated;

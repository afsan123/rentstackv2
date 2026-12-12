-- The ledger: double-entry books for each tenancy.
--
-- Money is bigint poisha. Every journal entry is a set of lines that sums to
-- zero (debits positive, credits negative). Entries and lines are append-only:
-- a mistake is fixed by a new entry, never an edit. RentStack records what the
-- tenant owes and what the owner has been paid; it never holds the money.
--
-- Accounts (the tenant's own sub-ledger; one set per tenancy):
--   receivable        what the tenant owes. A credit balance never lingers:
--                     it moves to advance.
--   advance           money the tenant has paid ahead (a liability to them).
--   income_rent, income_service, income_adjustment
--   received          money the owner has been paid.
--
-- Only the posting functions write. They are security definer, check the
-- caller, and serialise per tenancy. Callers need both finance.read and
-- finance.write, which owners and managers hold and caretakers do not:
-- a caretaker's cash goes through the owner's confirmation first.

create type public.ledger_account as enum (
  'receivable', 'advance', 'income_rent', 'income_service',
  'income_adjustment', 'received'
);

create table public.journal_entries (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  tenancy_id uuid not null,
  kind text not null check (kind in
    ('charge', 'adjustment', 'payment', 'advance_applied', 'advance_held')),
  -- First day of the month billed; null for a payment.
  period date check (period is null or period = date_trunc('month', period)::date),
  -- The day the money moved or the charge applies.
  on_date date not null default current_date,
  memo text,
  -- Makes a posting safe to repeat (for example a claim id). Unique per org.
  ref text check (ref is null or length(btrim(ref)) > 0),
  posted_by uuid,
  posted_at timestamptz not null default now(),
  unique (id, org_id),
  foreign key (tenancy_id, org_id) references public.tenancies (id, org_id)
    on delete restrict
);
create index journal_entries_tenancy_idx on public.journal_entries (tenancy_id);
create index journal_entries_org_idx on public.journal_entries (org_id);
create unique index journal_entries_ref_idx on public.journal_entries (org_id, ref)
  where ref is not null;
-- One charge per tenancy per month.
create unique index journal_entries_one_charge_idx
  on public.journal_entries (tenancy_id, period) where kind = 'charge';

create table public.journal_lines (
  id uuid primary key default gen_random_uuid(),
  entry_id uuid not null,
  org_id uuid not null,
  account public.ledger_account not null,
  -- Debit positive, credit negative.
  amount bigint not null check (amount <> 0),
  foreign key (entry_id, org_id) references public.journal_entries (id, org_id)
    on delete restrict
);
create index journal_lines_entry_idx on public.journal_lines (entry_id);
create index journal_lines_org_idx on public.journal_lines (org_id);

-- Every entry sums to zero and has lines. Checked at commit, so the lines can
-- be inserted one at a time.
create function private.check_entry_balanced() returns trigger
language plpgsql set search_path = ''
as $$
declare
  v_entry uuid;
  v_sum bigint;
  v_count int;
begin
  if tg_table_name = 'journal_entries' then
    v_entry := new.id;
  else
    v_entry := new.entry_id;
  end if;
  select coalesce(sum(amount), 0), count(*) into v_sum, v_count
  from public.journal_lines where entry_id = v_entry;
  if v_count < 2 or v_sum <> 0 then
    raise exception 'journal entry % does not balance', v_entry
      using errcode = '23514';
  end if;
  return null;
end $$;
revoke execute on function private.check_entry_balanced() from public, anon, authenticated;

create constraint trigger journal_entries_balanced
  after insert on public.journal_entries
  deferrable initially deferred
  for each row execute function private.check_entry_balanced();
create constraint trigger journal_lines_balanced
  after insert on public.journal_lines
  deferrable initially deferred
  for each row execute function private.check_entry_balanced();

-- Defence in depth: even a role that somehow holds the privilege cannot edit.
create function private.ledger_is_append_only() returns trigger
language plpgsql set search_path = ''
as $$
begin
  raise exception 'the ledger is append-only' using errcode = '42501';
end $$;
revoke execute on function private.ledger_is_append_only() from public, anon, authenticated;
create trigger journal_entries_append_only
  before update or delete on public.journal_entries
  for each row execute function private.ledger_is_append_only();
create trigger journal_lines_append_only
  before update or delete on public.journal_lines
  for each row execute function private.ledger_is_append_only();

-- Reading: owners and managers (finance.read) and the tenant of that tenancy.
create function private.is_tenant_of_tenancy(p_tenancy uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tenancies t
    where t.id = p_tenancy and t.tenant_user_id = (select auth.uid())
  );
$$;
revoke execute on function private.is_tenant_of_tenancy(uuid) from public, anon;
grant execute on function private.is_tenant_of_tenancy(uuid) to authenticated;

alter table public.journal_entries enable row level security;
alter table public.journal_lines enable row level security;
revoke all on public.journal_entries, public.journal_lines from anon, authenticated;
grant select on public.journal_entries, public.journal_lines to authenticated;

create policy journal_entries_select on public.journal_entries
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read'))
         or (select private.is_tenant_of_tenancy(tenancy_id)));
create policy journal_lines_select on public.journal_lines
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read'))
         or exists (
           select 1 from public.journal_entries e
           where e.id = entry_id and e.org_id = journal_lines.org_id
             and (select private.is_tenant_of_tenancy(e.tenancy_id))));

-- What each tenancy owes now and what it holds in advance. Runs as the caller,
-- so it shows exactly the entries they may read.
create view public.tenancy_balances with (security_invoker = true) as
select e.org_id, e.tenancy_id,
  coalesce(sum(l.amount) filter (where l.account = 'receivable'), 0)::bigint as owed,
  coalesce(-sum(l.amount) filter (where l.account = 'advance'), 0)::bigint as advance
from public.journal_entries e
join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
group by e.org_id, e.tenancy_id;
revoke all on public.tenancy_balances from anon, authenticated;
grant select on public.tenancy_balances to authenticated;

-- ---------------------------------------------------------------------------
-- Posting
-- ---------------------------------------------------------------------------

-- Returns the tenancy's organization, or raises when the caller may not post.
-- Takes a per-tenancy lock so two postings cannot interleave.
create function private.begin_posting(p_tenancy uuid) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid;
begin
  select org_id into v_org from public.tenancies where id = p_tenancy;
  if not coalesce(
       private.has_org_capability(v_org, 'finance.read')
       and private.has_org_capability(v_org, 'finance.write'), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(p_tenancy::text, 0));
  return v_org;
end $$;
revoke execute on function private.begin_posting(uuid) from public, anon;
grant execute on function private.begin_posting(uuid) to authenticated;

-- Writes one entry. p_lines is [{"account": "...", "amount": n}, ...].
create function private.add_entry(
  p_org uuid, p_tenancy uuid, p_kind text, p_period date, p_on date,
  p_memo text, p_ref text, p_lines jsonb
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  insert into public.journal_entries
    (id, org_id, tenancy_id, kind, period, on_date, memo, ref, posted_by)
  values (v_id, p_org, p_tenancy, p_kind, p_period, p_on, p_memo, p_ref,
          (select auth.uid()));
  insert into public.journal_lines (entry_id, org_id, account, amount)
  select v_id, p_org, (l ->> 'account')::public.ledger_account, (l ->> 'amount')::bigint
  from jsonb_array_elements(p_lines) as l;
  return v_id;
end $$;
revoke execute on function private.add_entry(uuid, uuid, text, date, date, text, text, jsonb)
  from public, anon, authenticated;

-- A credit left on receivable moves to advance; an advance is applied to what
-- is owed, as far as it goes. Called after every posting.
create function private.rebalance(p_org uuid, p_tenancy uuid, p_on date)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_owed bigint;
  v_advance bigint;
  v_move bigint;
begin
  select
    coalesce(sum(l.amount) filter (where l.account = 'receivable'), 0),
    coalesce(-sum(l.amount) filter (where l.account = 'advance'), 0)
  into v_owed, v_advance
  from public.journal_entries e
  join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
  where e.tenancy_id = p_tenancy and e.org_id = p_org;

  if v_owed < 0 then
    v_move := -v_owed;
    perform private.add_entry(p_org, p_tenancy, 'advance_held', null, p_on,
      'Paid more than was owed',  null,
      jsonb_build_array(
        jsonb_build_object('account', 'receivable', 'amount', v_move),
        jsonb_build_object('account', 'advance', 'amount', -v_move)));
  elsif v_owed > 0 and v_advance > 0 then
    v_move := least(v_owed, v_advance);
    perform private.add_entry(p_org, p_tenancy, 'advance_applied', null, p_on,
      'Advance applied', null,
      jsonb_build_array(
        jsonb_build_object('account', 'advance', 'amount', v_move),
        jsonb_build_object('account', 'receivable', 'amount', -v_move)));
  end if;
end $$;
revoke execute on function private.rebalance(uuid, uuid, date) from public, anon, authenticated;

-- Charge a month's rent and service charge, as they stand on the tenancy now.
-- Safe to repeat: a month already charged returns its entry.
create function public.post_charges(p_tenancy uuid, p_period date)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid := private.begin_posting(p_tenancy);
  v_t public.tenancies;
  v_id uuid;
begin
  if p_period is null or p_period <> date_trunc('month', p_period)::date then
    raise exception 'period must be the first day of a month' using errcode = '22023';
  end if;
  select id into v_id from public.journal_entries
  where tenancy_id = p_tenancy and kind = 'charge' and period = p_period;
  if found then return v_id; end if;

  select * into v_t from public.tenancies where id = p_tenancy;
  if v_t.rent + v_t.service_charge <= 0 then
    raise exception 'nothing to charge' using errcode = '22023';
  end if;

  v_id := private.add_entry(v_org, p_tenancy, 'charge', p_period, current_date,
    null, null,
    jsonb_build_array(
      jsonb_build_object('account', 'receivable', 'amount', v_t.rent + v_t.service_charge))
    || case when v_t.rent > 0 then jsonb_build_array(
         jsonb_build_object('account', 'income_rent', 'amount', -v_t.rent))
       else '[]'::jsonb end
    || case when v_t.service_charge > 0 then jsonb_build_array(
         jsonb_build_object('account', 'income_service', 'amount', -v_t.service_charge))
       else '[]'::jsonb end);
  perform private.rebalance(v_org, p_tenancy, current_date);
  return v_id;
end $$;

-- A correction to a month already charged. Positive adds to what is owed;
-- negative is a discount. Posted bills are never edited.
create function public.post_adjustment(
  p_tenancy uuid, p_period date, p_label text, p_amount bigint
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid := private.begin_posting(p_tenancy);
  v_id uuid;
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
  v_id := private.add_entry(v_org, p_tenancy, 'adjustment', p_period, current_date,
    btrim(p_label), null,
    jsonb_build_array(
      jsonb_build_object('account', 'receivable', 'amount', p_amount),
      jsonb_build_object('account', 'income_adjustment', 'amount', -p_amount)));
  perform private.rebalance(v_org, p_tenancy, current_date);
  return v_id;
end $$;

-- Money the owner has been paid. p_ref identifies the payment (the confirmed
-- claim), so confirming twice posts once and returns the same entry.
create function public.post_payment(
  p_tenancy uuid, p_amount bigint, p_ref text, p_on date default current_date
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid := private.begin_posting(p_tenancy);
  v_id uuid;
begin
  if p_amount is null or p_amount <= 0 then
    raise exception 'amount must be positive' using errcode = '22023';
  end if;
  if p_ref is null or length(btrim(p_ref)) = 0 then
    raise exception 'a payment reference is required' using errcode = '22023';
  end if;
  select id into v_id from public.journal_entries
  where org_id = v_org and ref = p_ref and tenancy_id = p_tenancy;
  if found then return v_id; end if;

  v_id := private.add_entry(v_org, p_tenancy, 'payment', null, coalesce(p_on, current_date),
    null, p_ref,
    jsonb_build_array(
      jsonb_build_object('account', 'received', 'amount', p_amount),
      jsonb_build_object('account', 'receivable', 'amount', -p_amount)));
  perform private.rebalance(v_org, p_tenancy, coalesce(p_on, current_date));
  return v_id;
end $$;

revoke execute on function public.post_charges(uuid, date),
  public.post_adjustment(uuid, date, text, bigint),
  public.post_payment(uuid, bigint, text, date) from public, anon;
grant execute on function public.post_charges(uuid, date),
  public.post_adjustment(uuid, date, text, bigint),
  public.post_payment(uuid, bigint, text, date) to authenticated;

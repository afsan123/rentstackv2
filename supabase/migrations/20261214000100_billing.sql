-- Bills sit on top of the ledger. A bill is a monthly statement for one
-- tenancy: it points at the charge entry and carries the due date and the
-- moment it was sent. What it totals and what is paid come from the ledger
-- (bill_summaries), never from a copy on the bill, so they cannot drift.
--
-- Nothing here is written by the app directly. Bills, links and the sms outbox
-- are written by functions (the billing run, link and sms functions). Links and
-- the outbox are readable by nobody: a link is a bearer secret (only its hash
-- is stored) and the outbox holds phone numbers.

create table public.bills (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  tenancy_id uuid not null,
  -- First day of the month billed.
  period date not null check (period = date_trunc('month', period)::date),
  due_date date not null,
  charge_entry_id uuid,
  sent_at timestamptz,
  created_at timestamptz not null default now(),
  unique (id, org_id),
  unique (tenancy_id, period),
  foreign key (tenancy_id, org_id) references public.tenancies (id, org_id)
    on delete restrict,
  foreign key (charge_entry_id, org_id) references public.journal_entries (id, org_id)
    on delete restrict
);
create index bills_org_idx on public.bills (org_id);
create index bills_charge_entry_idx on public.bills (charge_entry_id, org_id);

-- A bill's link for the tenant. Only a hash of the token is kept.
create table public.bill_links (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  bill_id uuid not null,
  token_hash bytea not null unique,
  expires_at timestamptz not null,
  revoked_at timestamptz,
  opened_at timestamptz,
  foreign key (bill_id, org_id) references public.bills (id, org_id)
    on delete restrict
);
create index bill_links_org_idx on public.bill_links (org_id);
create index bill_links_bill_idx on public.bill_links (bill_id, org_id);

-- Messages waiting to go out. body is null until it is rendered.
create table public.sms_outbox (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  bill_id uuid not null,
  to_phone text not null check (length(btrim(to_phone)) > 0),
  body text,
  attempts int not null default 0 check (attempts >= 0),
  sent_at timestamptz,
  last_error text,
  created_at timestamptz not null default now(),
  foreign key (bill_id, org_id) references public.bills (id, org_id)
    on delete restrict
);
create index sms_outbox_org_idx on public.sms_outbox (org_id);
create index sms_outbox_bill_idx on public.sms_outbox (bill_id, org_id);

-- Where the owner takes rent: one account per channel.
create table public.payment_channels (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  channel text not null check (channel in ('bkash', 'nagad', 'rocket', 'bank')),
  account text not null check (length(btrim(account)) > 0),
  created_at timestamptz not null default now(),
  unique (org_id, channel)
);

alter table public.bills enable row level security;
alter table public.bill_links enable row level security;
alter table public.sms_outbox enable row level security;
alter table public.payment_channels enable row level security;

revoke all on public.bills, public.bill_links, public.sms_outbox,
  public.payment_channels from anon, authenticated;
grant select on public.bills, public.payment_channels to authenticated;

-- Owners and managers (finance.read) and the tenant of that tenancy.
create policy bills_select on public.bills
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read'))
         or (select private.is_tenant_of_tenancy(tenancy_id)));
create policy payment_channels_select on public.payment_channels
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'finance.read')));
-- bill_links and sms_outbox: no policy and no grant, so nobody reads them
-- except through functions.
create policy bill_links_none on public.bill_links
  for select to authenticated using (false);
create policy sms_outbox_none on public.sms_outbox
  for select to authenticated using (false);

-- What each bill totals, what has been paid against it and what is left, all
-- from the ledger. total: the income lines of the month's charge and its
-- adjustments. paid: the tenancy's payments and applied advances, allocated to
-- its bills oldest first, never more than a bill's total. Runs as the caller.
create view public.bill_summaries with (security_invoker = true) as
with totals as (
  select b.id as bill_id, b.org_id, b.tenancy_id, b.period, b.due_date, b.sent_at,
    coalesce((
      select -sum(l.amount)
      from public.journal_entries e
      join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
      where e.tenancy_id = b.tenancy_id and e.org_id = b.org_id
        and e.period = b.period and e.kind in ('charge', 'adjustment')
        and l.account in ('income_rent', 'income_service', 'income_adjustment')
    ), 0)::bigint as total
  from public.bills b
), credits as (
  select e.tenancy_id, e.org_id, -sum(l.amount)::bigint as credit
  from public.journal_entries e
  join public.journal_lines l on l.entry_id = e.id and l.org_id = e.org_id
  where e.kind in ('payment', 'advance_applied') and l.account = 'receivable'
  group by e.tenancy_id, e.org_id
), allocated as (
  select t.*,
    least(t.total, greatest(0,
      coalesce(c.credit, 0) - coalesce(
        sum(t.total) over (partition by t.tenancy_id order by t.period
                           rows between unbounded preceding and 1 preceding), 0)
    ))::bigint as paid
  from totals t
  left join credits c on c.tenancy_id = t.tenancy_id and c.org_id = t.org_id
)
select bill_id, org_id, tenancy_id, period, due_date, sent_at, total, paid,
  (total - paid)::bigint as owed
from allocated;
revoke all on public.bill_summaries from anon, authenticated;
grant select on public.bill_summaries to authenticated;

-- Owner only: set where a channel's money goes. Saving a channel again
-- replaces its account.
create function public.save_payment_channel(p_org uuid, p_channel text, p_account text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid;
begin
  if not coalesce(private.has_org_role(p_org, array['owner']::public.org_role[]), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_account is null or length(btrim(p_account)) = 0 then
    raise exception 'an account is required' using errcode = '22023';
  end if;
  insert into public.payment_channels (org_id, channel, account)
  values (p_org, p_channel, btrim(p_account))
  on conflict (org_id, channel) do update set account = excluded.account
  returning id into v_id;
  return v_id;
end $$;
revoke execute on function public.save_payment_channel(uuid, text, text) from public, anon;
grant execute on function public.save_payment_channel(uuid, text, text) to authenticated;

-- Reversing a wrong payment. The books are append-only, so a payment that was
-- confirmed by mistake (wrong tenant, wrong amount, money never arrived) is
-- undone by a new entry that mirrors it: received goes down and the tenant
-- owes the amount again. Only an owner may do it, with a reason, and only
-- once per payment. The payment's receipt is kept and marked void.
--
-- "Undo for 10 seconds" in the app is a delayed commit and never reaches
-- here; this is for anything later.

alter table public.journal_entries drop constraint journal_entries_kind_check;
alter table public.journal_entries add constraint journal_entries_kind_check
  check (kind in ('charge', 'adjustment', 'payment', 'payment_reversal',
                  'advance_applied', 'advance_held'));

-- A reversal takes back credit on the receivable, so it counts in the credits
-- that bill_summaries allocates to bills.
create or replace view public.bill_summaries with (security_invoker = true) as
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
  where e.kind in ('payment', 'payment_reversal', 'advance_held', 'advance_applied') and l.account = 'receivable'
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


create function public.post_payment_reversal(
  p_tenancy uuid, p_original_entry uuid, p_reason text
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_org uuid := private.begin_posting(p_tenancy);
  v_orig public.journal_entries;
  v_amount bigint;
  v_ref text := 'rev:' || p_original_entry::text;
  v_id uuid;
begin
  if not coalesce(private.has_org_role(v_org, array['owner']::public.org_role[]), false) then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_reason is null or length(btrim(p_reason)) = 0 then
    raise exception 'a reason is required' using errcode = '22023';
  end if;
  select * into v_orig from public.journal_entries
  where id = p_original_entry and org_id = v_org and tenancy_id = p_tenancy and kind = 'payment';
  if not found then
    raise exception 'not a payment of this tenancy' using errcode = '22023';
  end if;
  select id into v_id from public.journal_entries where org_id = v_org and ref = v_ref;
  if found then return v_id; end if;

  select l.amount into v_amount from public.journal_lines l
  where l.entry_id = v_orig.id and l.org_id = v_org and l.account = 'received';

  v_id := private.add_entry(v_org, p_tenancy, 'payment_reversal', null, current_date,
    btrim(p_reason), v_ref,
    jsonb_build_array(
      jsonb_build_object('account', 'receivable', 'amount', v_amount),
      jsonb_build_object('account', 'received', 'amount', -v_amount)));
  perform private.rebalance(v_org, p_tenancy, current_date);

  update public.receipts
  set voided_at = now(), void_reason = btrim(p_reason)
  where org_id = v_org and claim_id::text = substr(coalesce(v_orig.ref, ''), length('claim:') + 1)
    and coalesce(v_orig.ref, '') like 'claim:%' and voided_at is null;
  return v_id;
end $$;
revoke execute on function public.post_payment_reversal(uuid, uuid, text) from public, anon;
grant execute on function public.post_payment_reversal(uuid, uuid, text) to authenticated;

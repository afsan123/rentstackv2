-- bill_summaries counted payments and applied advances as what was paid. But
-- a payment that exceeds what is owed is moved to the advance by an
-- advance_held entry (it debits the receivable), and the same money is counted
-- again when it is later applied. Credits are now the net credit on the
-- receivable of payments, held advances and applied advances: money held and
-- then applied nets to the payment alone, so it is counted once.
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
  where e.kind in ('payment', 'advance_held', 'advance_applied') and l.account = 'receivable'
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

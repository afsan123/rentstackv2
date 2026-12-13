-- The tenant page reads a bill from the link in the text message, without
-- signing in. This is the only door: anon holds no privilege on any table, and
-- tenants cannot read payment_channels, so a definer function hands over
-- exactly one bill and the owner's channels, and nothing else.
--
-- The token is 64 hex characters and only its hash is stored (see
-- private.new_bill_link: sha256 of the hex text). Anything else (expired,
-- revoked, unknown, wrong length, not hex, null) returns no rows, the same way
-- every time, and never raises. The function is volatile: the first successful
-- read sets bill_links.opened_at.
--
-- items come from the ledger lines of the bill's month: income_rent is rent,
-- income_service is serviceCharge, and each adjustment entry is one
-- adjustment whose note is its memo. Charges are positive; a discount is
-- negative. total is their sum, which is what bill_summaries.total sums.

create function public.get_bill_by_token(p_token text)
returns table (
  token text, unit text, building text, period date, due_date date,
  items jsonb, total bigint, channels jsonb, has_pending_claim boolean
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
    coalesce((select jsonb_agg(jsonb_build_object('channel', c.channel, 'account', c.account)
                               order by case c.channel when 'bkash' then 1 when 'nagad' then 2
                                                       when 'rocket' then 3 else 4 end)
              from public.payment_channels c where c.org_id = v_bill.org_id), '[]'::jsonb),
    false
  from public.tenancies t
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  join public.properties p on p.id = u.property_id and p.org_id = u.org_id
  where t.id = v_bill.tenancy_id and t.org_id = v_bill.org_id;
end $$;
revoke execute on function public.get_bill_by_token(text) from public;
grant execute on function public.get_bill_by_token(text) to anon, authenticated;

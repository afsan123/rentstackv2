-- Tenancies hold tenant personal data (name, phone), so reading them is a
-- named capability (tenant.pii.read: owners and managers). Caretakers get a
-- name-only view. A tenant reaches only their own tenancy, unit and property.

create table public.tenancies (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  unit_id uuid not null,
  -- Set when the tenant has an account; null while they are only a record.
  tenant_user_id uuid references auth.users (id) on delete set null,
  tenant_name text not null check (length(btrim(tenant_name)) > 0),
  -- E.164, or null when unknown.
  phone text check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  rent bigint not null check (rent >= 0),
  service_charge bigint not null default 0 check (service_charge >= 0),
  currency text not null default 'BDT' check (currency = 'BDT'),
  due_day smallint not null default 5 check (due_day between 1 and 28),
  started_on date not null,
  ended_on date check (ended_on is null or ended_on >= started_on),
  created_at timestamptz not null default now(),
  unique (id, org_id),
  foreign key (unit_id, org_id) references public.units (id, org_id) on delete cascade
);
create index tenancies_org_id_idx on public.tenancies (org_id);
create index tenancies_unit_id_idx on public.tenancies (unit_id);
create index tenancies_tenant_user_id_idx on public.tenancies (tenant_user_id)
  where tenant_user_id is not null;
-- One current tenancy per unit.
create unique index tenancies_one_active_per_unit on public.tenancies (unit_id)
  where ended_on is null;

create function private.is_tenant_in_org(p_org uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tenancies t
    where t.org_id = p_org
      and t.tenant_user_id = (select auth.uid())
      and (t.ended_on is null or t.ended_on >= current_date)
  );
$$;

create function private.is_tenant_of_unit(p_unit uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tenancies t
    where t.unit_id = p_unit
      and t.tenant_user_id = (select auth.uid())
      and (t.ended_on is null or t.ended_on >= current_date)
  );
$$;

create function private.is_tenant_of_property(p_property uuid) returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.tenancies t
    join public.units u on u.id = t.unit_id and u.org_id = t.org_id
    where u.property_id = p_property
      and t.tenant_user_id = (select auth.uid())
      and (t.ended_on is null or t.ended_on >= current_date)
  );
$$;

revoke execute on function private.is_tenant_in_org(uuid),
  private.is_tenant_of_unit(uuid), private.is_tenant_of_property(uuid)
  from public, anon;
grant execute on function private.is_tenant_in_org(uuid),
  private.is_tenant_of_unit(uuid), private.is_tenant_of_property(uuid)
  to authenticated;

alter table public.tenancies enable row level security;
revoke all on public.tenancies from anon, authenticated;
grant select, insert, update, delete on public.tenancies to authenticated;

create policy tenancies_select on public.tenancies
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'tenant.pii.read'))
         or tenant_user_id = (select auth.uid()));
create policy tenancies_insert on public.tenancies
  for insert to authenticated
  with check ((select private.has_org_capability(org_id, 'property.write')));
create policy tenancies_update on public.tenancies
  for update to authenticated
  using ((select private.has_org_capability(org_id, 'property.write')))
  with check ((select private.has_org_capability(org_id, 'property.write')));
create policy tenancies_delete on public.tenancies
  for delete to authenticated
  using ((select private.has_org_capability(org_id, 'property.write')));

-- A tenant sees the unit and building they live in, and nothing else.
create policy units_select_tenant on public.units
  for select to authenticated
  using ((select private.is_tenant_of_unit(id)));
create policy properties_select_tenant on public.properties
  for select to authenticated
  using ((select private.is_tenant_of_property(id)));

-- Caretakers need to know who lives where, not phone numbers or rent. The view
-- runs with its owner's rights (so it can read tenancies) and filters each row
-- through the caller's own property permission.
create view public.tenancy_directory with (security_invoker = false) as
select t.id, t.org_id, t.unit_id, t.tenant_name
from public.tenancies t
join public.units u on u.id = t.unit_id and u.org_id = t.org_id
where t.ended_on is null
  and (select private.has_property_perm(u.property_id, 'ops.task'));

revoke all on public.tenancy_directory from anon, authenticated;
grant select on public.tenancy_directory to authenticated;

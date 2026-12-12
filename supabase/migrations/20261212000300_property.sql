-- Buildings (properties), their units, and which properties a caretaker
-- may work in. Every child row carries org_id and a composite foreign key to
-- its parent, so a row can never point at a parent from another organization.

create table public.properties (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  name text not null check (length(btrim(name)) > 0),
  area text not null check (length(btrim(area)) > 0),
  created_at timestamptz not null default now(),
  unique (id, org_id)
);
create index properties_org_id_idx on public.properties (org_id);

create table public.units (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null,
  property_id uuid not null,
  code text not null check (length(btrim(code)) > 0),
  floor integer not null,
  -- Poisha (1 taka = 100 poisha).
  default_rent bigint not null check (default_rent >= 0),
  currency text not null default 'BDT' check (currency = 'BDT'),
  occupancy text not null
    check (occupancy in ('occupied', 'vacant', 'notice_given', 'under_repair')),
  created_at timestamptz not null default now(),
  unique (id, org_id),
  unique (property_id, code),
  foreign key (property_id, org_id)
    references public.properties (id, org_id) on delete cascade
);
create index units_org_id_idx on public.units (org_id);

-- Owners and managers reach every property of their organization. A
-- caretaker reaches only the properties listed here, and only while they are
-- still a member: the composite key removes the scope with the membership.
create table public.member_property_scopes (
  user_id uuid not null,
  org_id uuid not null,
  property_id uuid not null,
  primary key (user_id, property_id),
  foreign key (property_id, org_id)
    references public.properties (id, org_id) on delete cascade,
  foreign key (org_id, user_id)
    references public.memberships (org_id, user_id) on delete cascade
);
create index member_property_scopes_property_idx
  on public.member_property_scopes (property_id);

create function private.has_property_perm(p_property uuid, p_cap public.capability)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.properties p
    join public.memberships m
      on m.org_id = p.org_id and m.user_id = (select auth.uid())
    join public.role_capabilities rc
      on rc.role = m.role and rc.capability = p_cap
    where p.id = p_property
      and (
        m.role in ('owner', 'manager')
        or exists (
          select 1 from public.member_property_scopes s
          where s.user_id = m.user_id and s.property_id = p.id
        )
      )
  );
$$;
revoke execute on function private.has_property_perm(uuid, public.capability) from public, anon;
grant execute on function private.has_property_perm(uuid, public.capability) to authenticated;

alter table public.properties enable row level security;
alter table public.units enable row level security;
alter table public.member_property_scopes enable row level security;

revoke all on public.properties, public.units, public.member_property_scopes
  from anon, authenticated;
grant select, insert, update, delete on public.properties, public.units to authenticated;
grant select, insert, delete on public.member_property_scopes to authenticated;

-- properties
create policy properties_select on public.properties
  for select to authenticated
  using ((select private.has_property_perm(id, 'ops.task'))
         or (select private.has_property_perm(id, 'finance.read')));
create policy properties_insert on public.properties
  for insert to authenticated
  with check ((select private.has_org_capability(org_id, 'property.write')));
create policy properties_update on public.properties
  for update to authenticated
  using ((select private.has_property_perm(id, 'property.write')))
  with check ((select private.has_org_capability(org_id, 'property.write')));
create policy properties_delete on public.properties
  for delete to authenticated
  using ((select private.has_property_perm(id, 'property.write')));

-- units
create policy units_select on public.units
  for select to authenticated
  using ((select private.has_property_perm(property_id, 'ops.task'))
         or (select private.has_property_perm(property_id, 'finance.read')));
create policy units_insert on public.units
  for insert to authenticated
  with check ((select private.has_property_perm(property_id, 'property.write')));
create policy units_update on public.units
  for update to authenticated
  using ((select private.has_property_perm(property_id, 'property.write')))
  with check ((select private.has_property_perm(property_id, 'property.write')));
create policy units_delete on public.units
  for delete to authenticated
  using ((select private.has_property_perm(property_id, 'property.write')));

-- scopes: you see your own; people who manage the organization see and edit all.
create policy scopes_select_own on public.member_property_scopes
  for select to authenticated using (user_id = (select auth.uid()));
create policy scopes_select_manager on public.member_property_scopes
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')));
create policy scopes_insert_manager on public.member_property_scopes
  for insert to authenticated
  with check ((select private.has_org_capability(org_id, 'org.manage')));
create policy scopes_delete_manager on public.member_property_scopes
  for delete to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')));

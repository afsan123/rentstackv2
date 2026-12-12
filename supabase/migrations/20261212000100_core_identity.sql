-- Who belongs to which organization, and what each role may do.
-- Authorization lives in these tables, never in JWT claims, so removing a
-- membership takes effect on the next request.

create type public.org_role as enum ('owner', 'manager', 'staff');

-- Named capabilities. Roles are presets of capabilities, so new roles
-- (accountant, security) need data, not new policies.
create type public.capability as enum (
  'org.manage',
  'property.write',
  'tenant.pii.read',
  'finance.read',
  'finance.write',
  'ops.task'
);

create table public.organizations (
  id uuid primary key default gen_random_uuid(),
  name text not null check (length(btrim(name)) > 0),
  created_at timestamptz not null default now()
);

create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  created_at timestamptz not null default now()
);

create table public.memberships (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.org_role not null,
  created_at timestamptz not null default now(),
  unique (org_id, user_id)
);
-- Policies look memberships up by user; (org_id, user_id) is covered by the unique index.
create index memberships_user_id_idx on public.memberships (user_id);

create table public.role_capabilities (
  role public.org_role not null,
  capability public.capability not null,
  primary key (role, capability)
);

insert into public.role_capabilities (role, capability)
select 'owner', c from unnest(enum_range(null::public.capability)) as c;
insert into public.role_capabilities (role, capability)
select 'manager', c from unnest(enum_range(null::public.capability)) as c
where c <> 'org.manage';
insert into public.role_capabilities (role, capability) values
  ('staff', 'ops.task'),
  ('staff', 'finance.write');

-- Least privilege: nothing for anon; signed-in users start with read only.
-- Writes are granted table by table in later migrations, behind policies.
alter table public.organizations enable row level security;
alter table public.profiles enable row level security;
alter table public.memberships enable row level security;
alter table public.role_capabilities enable row level security;

revoke all on public.organizations, public.profiles, public.memberships,
  public.role_capabilities from anon, authenticated;
grant select on public.organizations, public.memberships,
  public.role_capabilities to authenticated;
grant select on public.profiles to authenticated;
grant update (display_name) on public.profiles to authenticated;

create policy memberships_select_own on public.memberships
  for select to authenticated
  using (user_id = (select auth.uid()));

-- A member sees the organizations they belong to.
create policy organizations_select_member on public.organizations
  for select to authenticated
  using (id in (select m.org_id from public.memberships m
                where m.user_id = (select auth.uid())));

create policy role_capabilities_select on public.role_capabilities
  for select to authenticated using (true);

create policy profiles_select_own on public.profiles
  for select to authenticated using (user_id = (select auth.uid()));
create policy profiles_update_own on public.profiles
  for update to authenticated
  using (user_id = (select auth.uid()))
  with check (user_id = (select auth.uid()));

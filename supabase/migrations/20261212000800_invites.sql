-- Joining an organization by invite. An owner or manager names a phone number
-- or email; whoever signs in with that same phone or email can accept.
-- Staff and manager invites add a membership. A tenant invite links the
-- person to one tenancy (tenancies.tenant_user_id). Nobody can be invited as
-- an owner: owners only come from create_organization.
--
-- The table is closed to the API for writes. Everything goes through the
-- functions below, which check who is asking.

create table public.invites (
  id uuid primary key default gen_random_uuid(),
  org_id uuid not null references public.organizations (id) on delete cascade,
  -- Set for a staff or manager invite; null for a tenant invite.
  role public.org_role check (role is null or role in ('manager', 'staff')),
  -- Set for a tenant invite; null for a staff or manager invite.
  tenancy_id uuid,
  -- Buildings a staff member is given when they accept. Staff only see the
  -- properties they are assigned to; managers see them all.
  property_ids uuid[] not null default '{}',
  -- Digits only, with country code (8801711000001). Exactly one of phone and email.
  phone text check (phone ~ '^[0-9]{8,15}$'),
  email text check (email = lower(btrim(email)) and position('@' in email) > 1),
  invited_by uuid not null references auth.users (id) on delete cascade,
  expires_at timestamptz not null default now() + interval '14 days',
  accepted_by uuid references auth.users (id) on delete set null,
  accepted_at timestamptz,
  created_at timestamptz not null default now(),
  check (num_nonnulls(phone, email) = 1),
  check ((role is null) <> (tenancy_id is null)),
  check (property_ids = '{}' or role = 'staff'),
  foreign key (tenancy_id, org_id) references public.tenancies (id, org_id) on delete cascade
);
create index invites_org_id_idx on public.invites (org_id);
create index invites_phone_idx on public.invites (phone) where accepted_at is null;
create index invites_email_idx on public.invites (email) where accepted_at is null;
create index invites_invited_by_idx on public.invites (invited_by);
create index invites_accepted_by_idx on public.invites (accepted_by) where accepted_by is not null;

alter table public.invites enable row level security;
revoke all on public.invites from anon, authenticated;
grant select on public.invites to authenticated;

-- Owners and managers see their organization's invites (they hold phone
-- numbers, so the same capability as reading tenancies).
create policy invites_select on public.invites
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'tenant.pii.read')));

create trigger audit_invites after insert or update or delete on public.invites
  for each row execute function private.audit();

-- Digits only: "+880 1711-000001" becomes 8801711000001.
create function private.digits(p text) returns text
language sql immutable set search_path = ''
as $$ select nullif(regexp_replace(coalesce(p, ''), '[^0-9]', '', 'g'), '') $$;
revoke execute on function private.digits(text) from public, anon, authenticated;

-- Who is asking, by the phone and email on their verified account.
create function private.my_identity(out phone text, out email text)
language sql stable security definer set search_path = ''
as $$
  select private.digits(u.phone), lower(btrim(u.email))
  from auth.users u where u.id = (select auth.uid())
$$;
revoke execute on function private.my_identity() from public, anon, authenticated;

-- Creates an invite and returns its id. Staff and manager invites need
-- org.manage (owners); tenant invites need tenant.pii.read (owners, managers).
create function public.create_invite(
  p_org uuid,
  p_role public.org_role,
  p_tenancy uuid,
  p_phone text,
  p_email text,
  p_properties uuid[] default '{}'
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_phone text := private.digits(p_phone);
  v_email text := lower(nullif(btrim(p_email), ''));
  v_props uuid[] := coalesce(array(select distinct p from unnest(p_properties) as p), '{}');
  v_id uuid;
begin
  if v_uid is null then
    raise exception 'Sign in first' using errcode = '28000';
  end if;
  if p_tenancy is null then
    if p_role is null or p_role not in ('manager', 'staff') then
      raise exception 'Invite a manager or staff member' using errcode = '22023';
    end if;
    if not (select private.has_org_capability(p_org, 'org.manage')) then
      raise exception 'Not allowed' using errcode = '42501';
    end if;
  else
    if p_role is not null then
      raise exception 'A tenant invite has no role' using errcode = '22023';
    end if;
    if not (select private.has_org_capability(p_org, 'tenant.pii.read')) then
      raise exception 'Not allowed' using errcode = '42501';
    end if;
  end if;
  if num_nonnulls(v_phone, v_email) <> 1 then
    raise exception 'Give a phone number or an email, not both' using errcode = '22023';
  end if;

  if cardinality(v_props) > 0 then
    if p_role is distinct from 'staff' then
      raise exception 'Only staff are given buildings' using errcode = '22023';
    end if;
    if exists (select 1 from unnest(v_props) as p
               where not exists (select 1 from public.properties pr
                                 where pr.id = p and pr.org_id = p_org)) then
      raise exception 'That building is not in this organization' using errcode = '22023';
    end if;
  end if;

  insert into public.invites (org_id, role, tenancy_id, phone, email, property_ids, invited_by)
  values (p_org, p_role, p_tenancy, v_phone, v_email, v_props, v_uid)
  returning id into v_id;
  return v_id;
exception
  when foreign_key_violation then
    raise exception 'That tenancy is not in this organization' using errcode = '22023';
end $$;
revoke execute on function public.create_invite(uuid, public.org_role, uuid, text, text, uuid[])
  from public, anon;
grant execute on function public.create_invite(uuid, public.org_role, uuid, text, text, uuid[])
  to authenticated;

-- Pending invites for the signed-in user's phone or email.
create function public.my_invites()
returns table (id uuid, org_name text, role public.org_role, is_tenant boolean, expires_at timestamptz)
language sql stable security definer set search_path = ''
as $$
  select i.id, o.name, i.role, i.tenancy_id is not null, i.expires_at
  from public.invites i
  join public.organizations o on o.id = i.org_id
  cross join private.my_identity() me
  where i.accepted_at is null
    and i.expires_at > now()
    and ((i.phone is not null and i.phone = me.phone)
      or (i.email is not null and i.email = me.email))
  order by i.created_at
$$;
revoke execute on function public.my_invites() from public, anon;
grant execute on function public.my_invites() to authenticated;

-- Accepts one invite and returns the organization id.
create function public.accept_invite(p_invite uuid) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_inv public.invites;
  v_phone text;
  v_email text;
begin
  if v_uid is null then
    raise exception 'Sign in first' using errcode = '28000';
  end if;
  select * into v_inv from public.invites where id = p_invite for update;
  select m.phone, m.email into v_phone, v_email from private.my_identity() m;

  -- One message for every failure, so an id guess learns nothing.
  if v_inv.id is null
     or v_inv.accepted_at is not null
     or v_inv.expires_at <= now()
     or not coalesce((v_inv.phone is not null and v_inv.phone = v_phone)
                  or (v_inv.email is not null and v_inv.email = v_email), false) then
    raise exception 'This invite is not valid' using errcode = '42501';
  end if;

  if v_inv.role is not null then
    insert into public.memberships (org_id, user_id, role)
    values (v_inv.org_id, v_uid, v_inv.role)
    on conflict (org_id, user_id) do nothing;
    -- Buildings that were removed since the invite was made are skipped.
    insert into public.member_property_scopes (user_id, org_id, property_id)
    select v_uid, v_inv.org_id, pr.id
    from public.properties pr
    where pr.org_id = v_inv.org_id and pr.id = any (v_inv.property_ids)
    on conflict do nothing;
  else
    update public.tenancies set tenant_user_id = v_uid
    where id = v_inv.tenancy_id and org_id = v_inv.org_id
      and (tenant_user_id is null or tenant_user_id = v_uid);
    if not found then
      raise exception 'This invite is not valid' using errcode = '42501';
    end if;
  end if;

  update public.invites set accepted_by = v_uid, accepted_at = now() where id = v_inv.id;
  return v_inv.org_id;
end $$;
revoke execute on function public.accept_invite(uuid) from public, anon;
grant execute on function public.accept_invite(uuid) to authenticated;

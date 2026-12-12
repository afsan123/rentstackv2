-- Authorization helpers. They live in `private`, which the Data API does not
-- expose, are SECURITY DEFINER so policies can read memberships without
-- recursing into their own RLS, and fix search_path so nothing can be
-- shadowed. Each one checks the caller's identity itself via auth.uid().

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create function private.has_org_role(p_org uuid, p_roles public.org_role[])
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1 from public.memberships m
    where m.org_id = p_org
      and m.user_id = (select auth.uid())
      and m.role = any (p_roles)
  );
$$;

create function private.has_org_capability(p_org uuid, p_cap public.capability)
returns boolean
language sql stable security definer set search_path = ''
as $$
  select exists (
    select 1
    from public.memberships m
    join public.role_capabilities rc on rc.role = m.role
    where m.org_id = p_org
      and m.user_id = (select auth.uid())
      and rc.capability = p_cap
  );
$$;

revoke execute on function private.has_org_role(uuid, public.org_role[]) from public, anon;
revoke execute on function private.has_org_capability(uuid, public.capability) from public, anon;
grant execute on function private.has_org_role(uuid, public.org_role[]) to authenticated;
grant execute on function private.has_org_capability(uuid, public.capability) to authenticated;

-- Memberships: people who can manage the organization see and change them.
create policy memberships_select_manager on public.memberships
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')));

create policy memberships_insert_manager on public.memberships
  for insert to authenticated
  with check ((select private.has_org_capability(org_id, 'org.manage')));

create policy memberships_update_manager on public.memberships
  for update to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')))
  with check ((select private.has_org_capability(org_id, 'org.manage')));

create policy memberships_delete_manager on public.memberships
  for delete to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')));

grant insert, update, delete on public.memberships to authenticated;

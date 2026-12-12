-- Fixes from the Supabase advisors:
--  * one permissive SELECT policy per table instead of several (each extra
--    policy is evaluated on every query);
--  * the caretaker name directory is a function, not a SECURITY DEFINER view
--    (views run with their owner's rights and are easy to expose by accident).

-- memberships
drop policy memberships_select_own on public.memberships;
drop policy memberships_select_manager on public.memberships;
create policy memberships_select on public.memberships
  for select to authenticated
  using (user_id = (select auth.uid())
         or (select private.has_org_capability(org_id, 'org.manage')));

-- member_property_scopes
drop policy scopes_select_own on public.member_property_scopes;
drop policy scopes_select_manager on public.member_property_scopes;
create policy scopes_select on public.member_property_scopes
  for select to authenticated
  using (user_id = (select auth.uid())
         or (select private.has_org_capability(org_id, 'org.manage')));

-- properties
drop policy properties_select on public.properties;
drop policy properties_select_tenant on public.properties;
create policy properties_select on public.properties
  for select to authenticated
  using ((select private.has_property_perm(id, 'ops.task'))
         or (select private.has_property_perm(id, 'finance.read'))
         or (select private.is_tenant_of_property(id)));

-- units
drop policy units_select on public.units;
drop policy units_select_tenant on public.units;
create policy units_select on public.units
  for select to authenticated
  using ((select private.has_property_perm(property_id, 'ops.task'))
         or (select private.has_property_perm(property_id, 'finance.read'))
         or (select private.is_tenant_of_unit(id)));

-- Caretakers need to know who lives where, not phone numbers or rent. The
-- function returns four columns and only for properties the caller works in.
drop view public.tenancy_directory;
create function public.tenancy_directory()
returns table (id uuid, org_id uuid, unit_id uuid, tenant_name text)
language sql stable security definer set search_path = ''
as $$
  select t.id, t.org_id, t.unit_id, t.tenant_name
  from public.tenancies t
  join public.units u on u.id = t.unit_id and u.org_id = t.org_id
  where t.ended_on is null
    and (select private.has_property_perm(u.property_id, 'ops.task'));
$$;
revoke execute on function public.tenancy_directory() from public, anon;
grant execute on function public.tenancy_directory() to authenticated;

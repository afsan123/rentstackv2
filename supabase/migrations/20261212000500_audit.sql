-- An append-only record of every change to organizations, memberships,
-- scopes, properties, units and tenancies. Nobody can edit or delete it
-- through the API, not even an owner: there are no such privileges or policies.

create table public.audit_logs (
  id bigint generated always as identity primary key,
  at timestamptz not null default now(),
  -- null when the change was made with no signed-in user (migrations, worker).
  actor uuid,
  org_id uuid,
  table_name text not null,
  row_id uuid,
  action text not null check (action in ('insert', 'update', 'delete')),
  old_row jsonb,
  new_row jsonb
);
create index audit_logs_org_id_at_idx on public.audit_logs (org_id, at desc);

create function private.audit() returns trigger
language plpgsql security definer set search_path = ''
as $$
declare
  v_row jsonb := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
begin
  insert into public.audit_logs (actor, org_id, table_name, row_id, action, old_row, new_row)
  values (
    (select auth.uid()),
    case when tg_table_name = 'organizations'
         then (v_row ->> 'id')::uuid
         else (v_row ->> 'org_id')::uuid end,
    tg_table_name,
    (v_row ->> 'id')::uuid,
    lower(tg_op),
    case when tg_op in ('UPDATE', 'DELETE') then to_jsonb(old) end,
    case when tg_op in ('INSERT', 'UPDATE') then to_jsonb(new) end
  );
  return null;
end $$;
revoke execute on function private.audit() from public, anon, authenticated;

create trigger audit_organizations after insert or update or delete on public.organizations
  for each row execute function private.audit();
create trigger audit_memberships after insert or update or delete on public.memberships
  for each row execute function private.audit();
create trigger audit_member_property_scopes after insert or update or delete on public.member_property_scopes
  for each row execute function private.audit();
create trigger audit_properties after insert or update or delete on public.properties
  for each row execute function private.audit();
create trigger audit_units after insert or update or delete on public.units
  for each row execute function private.audit();
create trigger audit_tenancies after insert or update or delete on public.tenancies
  for each row execute function private.audit();

alter table public.audit_logs enable row level security;
revoke all on public.audit_logs from public, anon, authenticated, service_role;
grant select on public.audit_logs to authenticated;

create policy audit_logs_select on public.audit_logs
  for select to authenticated
  using ((select private.has_org_capability(org_id, 'org.manage')));

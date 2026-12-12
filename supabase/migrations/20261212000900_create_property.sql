-- A building and all its units in one step, so a failure never leaves a
-- building with half its units. It runs as the caller (security invoker), so
-- the same row-level security as a direct insert applies: only people who may
-- write properties in that organization can use it.

create function public.create_property(
  p_org uuid,
  p_name text,
  p_area text,
  -- [{"code": "1A", "floor": 1, "rent": 1850000}, ...] with rent in poisha.
  p_units jsonb
) returns uuid
language plpgsql security invoker set search_path = ''
as $$
declare
  v_property uuid;
begin
  if p_units is null or jsonb_typeof(p_units) <> 'array'
     or jsonb_array_length(p_units) = 0 then
    raise exception 'A building needs at least one unit' using errcode = '22023';
  end if;
  if jsonb_array_length(p_units) > 500 then
    raise exception 'Too many units in one go' using errcode = '22023';
  end if;

  -- The id is made here, with no RETURNING: the select policy looks the new
  -- row up by id, and it is not visible to that lookup until the statement ends.
  v_property := gen_random_uuid();
  insert into public.properties (id, org_id, name, area)
  values (v_property, p_org, btrim(p_name), btrim(p_area));

  insert into public.units (org_id, property_id, code, floor, default_rent, occupancy)
  select p_org, v_property, btrim(u ->> 'code'), (u ->> 'floor')::integer,
         (u ->> 'rent')::bigint, 'vacant'
  from jsonb_array_elements(p_units) as u;

  return v_property;
end $$;
revoke execute on function public.create_property(uuid, text, text, jsonb) from public, anon;
grant execute on function public.create_property(uuid, text, text, jsonb) to authenticated;

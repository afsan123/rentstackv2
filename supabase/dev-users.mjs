// Sets up four people on the LOCAL stack, one per role, so each can be tried
// on a phone. Run once after `pnpm db:reset` (with `pnpm db:start:api` up).
// Every number signs in with 123456 (see auth.sms.test_otp in config.jsonc).
// It uses the app's own flows through the API: no direct writes to auth.
const URL_ = process.env.LOCAL_SUPABASE_URL ?? 'http://127.0.0.1:54321';
// The local publishable key; it is the same on every local stack.
const KEY = process.env.LOCAL_SUPABASE_KEY ?? 'sb_publishable_ACJWlzQHlZjBrEguHvfOxg_3BJgxAaH';

const people = {
  owner: '+8801729530153',
  manager: '+8801334567890',
  caretaker: '+8801334567891',
  tenant: '+8801645879128',
};

async function call(path, { method = 'GET', token, body, prefer } = {}) {
  const res = await fetch(`${URL_}${path}`, {
    method,
    headers: {
      apikey: KEY,
      'content-type': 'application/json',
      ...(token ? { authorization: `Bearer ${token}` } : {}),
      ...(prefer ? { prefer } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  if (!res.ok) throw new Error(`${method} ${path}: ${res.status} ${text}`);
  return text ? JSON.parse(text) : null;
}

async function signIn(phone) {
  // The same number can ask for a code only every few seconds.
  for (let tries = 0; ; tries++) {
    try {
      await call('/auth/v1/otp', { method: 'POST', body: { phone } });
      break;
    } catch (e) {
      if (!e.message.includes(' 429 ') || tries >= 3) throw e;
      await new Promise((r) => setTimeout(r, 3500));
    }
  }
  const s = await call('/auth/v1/verify', {
    method: 'POST',
    body: { type: 'sms', phone, token: '123456' },
  });
  return s.access_token;
}

const rpc = (name, token, body) =>
  call(`/rest/v1/rpc/${name}`, { method: 'POST', token, body });

const digits = (p) => p.replace(/\D/g, '');

try {
  const owner = await signIn(people.owner);
  const existing = await call('/rest/v1/memberships?select=org_id', { token: owner });
  if (existing.length > 0) {
    console.error('The owner already has an organization. Run `pnpm db:reset` first.');
    process.exit(1);
  }

  const org = await rpc('create_organization', owner, { p_name: 'Demo Properties' });
  const building = await rpc('create_property', owner, {
    p_org: org,
    p_name: 'Green View',
    p_area: 'Mirpur',
    p_units: [
      { code: '1A', floor: 1, rent: 1850000 },
      { code: '1B', floor: 1, rent: 1850000 },
      { code: '2A', floor: 2, rent: 2000000 },
      { code: '2B', floor: 2, rent: 2000000 },
    ],
  });
  const [unit] = await call(
    `/rest/v1/units?select=id&property_id=eq.${building}&code=eq.1A`, { token: owner });

  const tenancy = crypto.randomUUID();
  await call('/rest/v1/tenancies', {
    method: 'POST', token: owner, prefer: 'return=minimal',
    body: {
      id: tenancy, org_id: org, unit_id: unit.id, tenant_name: 'Test Tenant',
      phone: people.tenant, rent: 1850000, service_charge: 200000,
      started_on: new Date().toISOString().slice(0, 10),
    },
  });
  await call(`/rest/v1/units?id=eq.${unit.id}`, {
    method: 'PATCH', token: owner, prefer: 'return=minimal',
    body: { occupancy: 'occupied' },
  });

  const invites = {
    manager: await rpc('create_invite', owner, {
      p_org: org, p_role: 'manager', p_tenancy: null,
      p_phone: digits(people.manager), p_email: null, p_properties: [] }),
    caretaker: await rpc('create_invite', owner, {
      p_org: org, p_role: 'staff', p_tenancy: null,
      p_phone: digits(people.caretaker), p_email: null, p_properties: [building] }),
    tenant: await rpc('create_invite', owner, {
      p_org: org, p_role: null, p_tenancy: tenancy,
      p_phone: digits(people.tenant), p_email: null, p_properties: [] }),
  };
  for (const [who, invite] of Object.entries(invites)) {
    await rpc('accept_invite', await signIn(people[who]), { p_invite: invite });
  }

  const month = new Date().toISOString().slice(0, 8) + '01';
  await rpc('post_charges', owner, { p_tenancy: tenancy, p_period: month });

  console.log('Ready. Every number signs in with code 123456:');
  console.log(`  owner      ${people.owner}   Demo Properties, building Green View`);
  console.log(`  manager    ${people.manager}`);
  console.log(`  caretaker  ${people.caretaker}   sees Green View only`);
  console.log(`  tenant     ${people.tenant}   unit 1A, this month charged`);
} catch (e) {
  console.error(e.message);
  process.exit(1);
}

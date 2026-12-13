// Sends the queued SMS. Who may call it:
//   - the service key (a scheduled call), or
//   - a signed-in owner or manager of any organization.
// Either way the claim itself runs with the service key, which is read only
// from the function's environment and never leaves it. One call sends up to
// 50 messages from every organization's queue; every message in the queue was
// put there by someone allowed to bill, so who triggers the send changes nothing.
import { createClient } from '@supabase/supabase-js';
import { deliverBatch, LogSmsProvider, type SmsProvider } from '../_shared/sms.ts';

const BATCH = 50;

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

// Compares without stopping at the first different byte.
function sameSecret(a: string, b: string): boolean {
  const x = new TextEncoder().encode(a);
  const y = new TextEncoder().encode(b);
  let diff = x.length ^ y.length;
  for (let i = 0; i < Math.max(x.length, y.length); i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
}

function providerFromEnv(): SmsProvider {
  const name = Deno.env.get('SMS_PROVIDER') ?? 'log';
  if (name === 'log') return new LogSmsProvider();
  throw new Error(`Unknown SMS_PROVIDER "${name}"`);
}

Deno.serve(async (req) => {
  if (req.method !== 'POST') return json({ error: 'method not allowed' }, 405);

  const url = Deno.env.get('SUPABASE_URL');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  if (!url || !serviceKey || !anonKey) return json({ error: 'not configured' }, 500);

  const auth = req.headers.get('Authorization') ?? '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
  if (!token) return json({ error: 'unauthorized' }, 401);

  if (!sameSecret(token, serviceKey)) {
    const user = createClient(url, anonKey, {
      global: { headers: { Authorization: `Bearer ${token}` } },
      auth: { persistSession: false },
    });
    const { data, error } = await user.auth.getUser(token);
    if (error || !data.user) return json({ error: 'unauthorized' }, 401);
    // Row-level security lets a person read their own memberships.
    const { data: roles, error: roleError } = await user
      .from('memberships')
      .select('role')
      .eq('user_id', data.user.id)
      .in('role', ['owner', 'manager'])
      .limit(1);
    if (roleError || !roles || roles.length === 0) return json({ error: 'forbidden' }, 403);
  }

  let provider: SmsProvider;
  try {
    provider = providerFromEnv();
  } catch (e) {
    return json({ error: e instanceof Error ? e.message : 'bad provider' }, 500);
  }

  const admin = createClient(url, serviceKey, { auth: { persistSession: false } });
  const { data: claimed, error: claimError } = await admin.rpc('claim_sms_batch', {
    p_limit: BATCH,
  });
  if (claimError) return json({ error: 'claim failed' }, 500);

  const rows = (claimed ?? []) as { id: string; to_phone: string; body: string }[];
  const results = await deliverBatch(
    rows.map((r) => ({ id: r.id, to: r.to_phone, body: r.body })),
    provider,
  );

  let sent = 0;
  let failed = 0;
  for (const r of results) {
    const { error } = await admin.rpc('finish_sms', { p_id: r.id, p_error: r.error });
    if (r.error === null && !error) sent++;
    else failed++;
  }
  return json({ sent, failed });
});

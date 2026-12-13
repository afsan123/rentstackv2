import { NextResponse } from 'next/server';
import { CLAIM_ERROR_STATUS, claimErrorCode, validateClaim, type Channel } from '@/lib/claim';
import { getSupabaseClient } from '@/lib/supabase';

const CHANNELS = new Set<Channel>(['bkash', 'nagad', 'rocket', 'bank', 'cash']);

export async function POST(request: Request) {
  let body: {
    token?: unknown;
    channel?: unknown;
    trx?: unknown;
    amount?: unknown;
    paidTo?: unknown;
  };
  try {
    body = await request.json();
  } catch {
    return NextResponse.json({ error: 'Invalid JSON' }, { status: 400 });
  }

  const token = typeof body.token === 'string' ? body.token.trim() : '';
  const channel = typeof body.channel === 'string' && CHANNELS.has(body.channel as Channel)
    ? (body.channel as Channel)
    : null;

  if (!token || !channel) {
    return NextResponse.json({ error: 'Missing token or channel' }, { status: 400 });
  }

  const result = validateClaim(
    channel,
    typeof body.trx === 'string' ? body.trx : '',
    typeof body.amount === 'string' ? body.amount : String(body.amount ?? ''),
    typeof body.paidTo === 'string' ? body.paidTo : '',
  );

  if (!result.ok) {
    return NextResponse.json({ error: 'Validation failed', errors: result.errors }, { status: 400 });
  }

  const supabase = getSupabaseClient();
  if (!supabase) {
    return NextResponse.json({ ok: true, demo: true }, { status: 201 });
  }

  const { data, error } = await supabase.rpc('submit_payment_claim', {
    p_token: token,
    p_channel: result.claim.channel,
    p_amount: result.claim.amount,
    p_trx_id: result.claim.trxId ?? null,
    p_paid_to: result.claim.paidTo ?? null,
  });

  if (error) {
    const code = claimErrorCode(error.message);
    return NextResponse.json({ error: code }, { status: CLAIM_ERROR_STATUS[code] });
  }

  return NextResponse.json({ ok: true, claimId: data }, { status: 201 });
}

import { parseTaka, toLatinDigits } from './money';

export type Channel = 'bkash' | 'nagad' | 'rocket' | 'bank' | 'cash';
export type ClaimField = 'trx' | 'paidTo' | 'amount';
export type Claim = { channel: Channel; amount: number; trxId?: string; paidTo?: string };

export function validateClaim(
  channel: Channel,
  trx: string,
  amountText: string,
  paidToText: string,
): { ok: true; claim: Claim } | { ok: false; errors: ClaimField[] } {
  const cash = channel === 'cash';
  const trxId = toLatinDigits(trx).replace(/\s/g, '').toUpperCase();
  const paidTo = paidToText.trim();
  const amount = parseTaka(amountText);
  const errors: ClaimField[] = [];
  if (!cash && !trxId) errors.push('trx');
  if (cash && !paidTo) errors.push('paidTo');
  if (!amount) errors.push('amount');
  if (errors.length) return { ok: false, errors };
  return { ok: true, claim: cash ? { channel, paidTo, amount: amount! } : { channel, trxId, amount: amount! } };
}

/** What the database can say about a claim; the page shows a sentence for each. */
export type ClaimErrorCode =
  | 'not_found'
  | 'duplicate_trx'
  | 'nothing_owed'
  | 'amount_exceeds_owed'
  | 'claim_pending'
  | 'invalid_claim'
  | 'failed';

export const CLAIM_ERROR_STATUS: Record<ClaimErrorCode, number> = {
  not_found: 404,
  duplicate_trx: 409,
  claim_pending: 409,
  nothing_owed: 422,
  amount_exceeds_owed: 422,
  invalid_claim: 400,
  failed: 500,
};

export function claimErrorCode(message: string): ClaimErrorCode {
  const known = Object.keys(CLAIM_ERROR_STATUS).filter((c) => c !== 'failed') as ClaimErrorCode[];
  return known.find((c) => message.includes(c)) ?? 'failed';
}

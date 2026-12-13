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

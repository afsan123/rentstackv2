import { describe, expect, it } from 'vitest';
import { CLAIM_ERROR_STATUS, claimErrorCode, validateClaim } from './claim';
import { getBill, getReceipt } from './demo-data';
import { formatTaka, parseTaka } from './money';
import { receiptPdfUrl } from './receipt-pdf';
import { strings } from './strings';

describe('money', () => {
  it('formats with lakh grouping', () => {
    expect(formatTaka(12500000).text).toBe('৳ 1,25,000');
    expect(formatTaka(2250050).text).toBe('৳ 22,500.50');
  });
  it('formats Bangla digits', () => {
    expect(formatTaka(12500000, 'bangla').text).toBe('৳ ১,২৫,০০০');
  });
  it('flags an advance without a minus sign', () => {
    expect(formatTaka(-500000)).toEqual({ text: '৳ 5,000', negative: true });
  });
  it('parses either digit set', () => {
    expect(parseTaka('২৮,৫০০')).toBe(2850000);
    expect(parseTaka('abc')).toBeNull();
  });
});

describe('links', () => {
  it('finds the demo bill', () => {
    expect(getBill('demo')?.total).toBe(2850000);
  });
  it('treats an unknown token as expired', () => {
    expect(getBill('nope')).toBeNull();
    expect(getBill('__proto__')).toBeNull();
  });
  it('has no receipt before a payment is confirmed', () => {
    expect(getReceipt('demo')).toBeNull();
    expect(getReceipt('demo-paid')?.number).toBe('RS-2026-0007');
  });
});

describe('claim', () => {
  it('normalises the TrxID and amount', () => {
    expect(validateClaim('bkash', ' bfk৭q২ ', '২০,০০০', '')).toEqual({
      ok: true,
      claim: { channel: 'bkash', trxId: 'BFK7Q2', amount: 2000000 },
    });
  });
  it('requires a TrxID unless paid in cash', () => {
    expect(validateClaim('bkash', '', '100', '')).toEqual({ ok: false, errors: ['trx'] });
    expect(validateClaim('cash', '', '100', '')).toEqual({ ok: false, errors: ['paidTo'] });
    expect(validateClaim('cash', '', '100', 'Karim').ok).toBe(true);
  });
  it('rejects a zero amount', () => {
    expect(validateClaim('bkash', 'A1', '0', '')).toEqual({ ok: false, errors: ['amount'] });
  });
});

describe('claim errors', () => {
  it('maps the database messages to codes and statuses', () => {
    expect(claimErrorCode('duplicate_trx')).toBe('duplicate_trx');
    expect(claimErrorCode('PostgrestError: amount_exceeds_owed')).toBe('amount_exceeds_owed');
    expect(claimErrorCode('something else')).toBe('failed');
    expect(CLAIM_ERROR_STATUS.duplicate_trx).toBe(409);
    expect(CLAIM_ERROR_STATUS.not_found).toBe(404);
  });
  it('has a sentence in both languages for every code', () => {
    for (const lang of ['en', 'bn'] as const) {
      for (const code of Object.keys(CLAIM_ERROR_STATUS)) {
        expect(strings[lang].claimError[code as keyof typeof strings.en.claimError]).toBeTruthy();
      }
    }
  });
});


describe('receipt pdf link', () => {
  it('points at the function with the token and language', () => {
    expect(receiptPdfUrl('https://p.supabase.co/', 'a'.repeat(64), 'bn')).toBe(
      `https://p.supabase.co/functions/v1/receipt-pdf?token=${'a'.repeat(64)}&lang=bn`,
    );
  });
  it('is absent without a project', () => {
    expect(receiptPdfUrl(undefined, 'a'.repeat(64), 'en')).toBeNull();
  });
});

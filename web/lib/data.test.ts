import { beforeEach, describe, expect, it, vi } from 'vitest';
import { billStatus, getBill, type BillData } from './data';
import { billItemLabel, strings } from './strings';
import { getSupabaseClient } from './supabase';

vi.mock('./supabase', () => ({ getSupabaseClient: vi.fn() }));

const rpc = vi.fn();
const row = {
  token: 'a'.repeat(64),
  unit: '4B',
  building: 'Rahman Villa',
  period: '2026-12-01',
  due_date: '2027-01-05',
  items: [
    { kind: 'rent', amount: 2800000, note: null },
    { kind: 'adjustment', amount: -50000, note: 'Lift repair credit' },
    { kind: 'adjustment', amount: 20000, note: null },
  ],
  total: '2770000',
  paid: '770000',
  owed: '2000000',
  channels: [
    { channel: 'rocket', account: '01912-000333' },
    { channel: 'bank', account: 'City Bank 1102' },
  ],
  has_pending_claim: true,
};

beforeEach(() => {
  rpc.mockReset();
  vi.mocked(getSupabaseClient).mockReturnValue({ rpc } as never);
});

describe('getBill with Supabase', () => {
  it('maps adjustment items with note and negative amount', async () => {
    rpc.mockResolvedValue({ data: [row], error: null });
    const bill = await getBill(row.token);
    expect(rpc).toHaveBeenCalledWith('get_bill_by_token', { p_token: row.token });
    expect(bill?.items).toEqual(row.items);
    expect(bill?.items[1]).toEqual({ kind: 'adjustment', amount: -50000, note: 'Lift repair credit' });
    expect(bill?.dueDate).toBe('2027-01-05');
    expect(bill?.channels.map((c) => c.channel)).toEqual(['rocket', 'bank']);
    expect(bill?.hasPendingClaim).toBe(true);
  });
  it('returns the total as a number', async () => {
    rpc.mockResolvedValue({ data: [row], error: null });
    expect((await getBill(row.token))?.total).toBe(2770000);
  });
  it('maps paid and owed to numbers, from bigint strings or numbers', async () => {
    rpc.mockResolvedValue({ data: [row], error: null });
    const bill = await getBill(row.token);
    expect(bill?.paid).toBe(770000);
    expect(bill?.owed).toBe(2000000);
    rpc.mockResolvedValue({ data: [{ ...row, paid: 0, owed: -5000 }], error: null });
    const adv = await getBill(row.token);
    expect(adv?.paid).toBe(0);
    expect(adv?.owed).toBe(-5000);
  });
  it('accepts a single row that is not wrapped in an array', async () => {
    rpc.mockResolvedValue({ data: row, error: null });
    expect((await getBill(row.token))?.unit).toBe('4B');
  });
  it('returns null for an empty array, null data or an error', async () => {
    rpc.mockResolvedValue({ data: [], error: null });
    expect(await getBill(row.token)).toBeNull();
    rpc.mockResolvedValue({ data: null, error: null });
    expect(await getBill(row.token)).toBeNull();
    rpc.mockResolvedValue({ data: null, error: { message: 'boom' } });
    expect(await getBill(row.token)).toBeNull();
    rpc.mockResolvedValue({ data: [row], error: { message: 'boom' } });
    expect(await getBill(row.token)).toBeNull();
  });
});

describe('getBill demo path', () => {
  it('uses demo data when there is no Supabase client', async () => {
    vi.mocked(getSupabaseClient).mockReturnValue(null);
    expect((await getBill('demo'))?.total).toBe(2850000);
    const demo = await getBill('demo');
    expect(demo?.paid).toBe(0);
    expect(demo?.owed).toBe(2850000);
    expect(demo && billStatus(demo)).toBe('due');
    expect(await getBill('nope')).toBeNull();
    expect(rpc).not.toHaveBeenCalled();
  });
});

describe('billItemLabel', () => {
  it('labels a negative adjustment as a discount in both languages', () => {
    const item = { kind: 'adjustment' as const, amount: -50000, note: 'Lift repair credit' };
    expect(billItemLabel(item, strings.en)).toEqual({ label: 'Discount', note: 'Lift repair credit' });
    expect(billItemLabel(item, strings.bn).label).toBe('ছাড়');
  });
  it('labels a positive adjustment and falls back without a note', () => {
    const item = { kind: 'adjustment' as const, amount: 20000, note: null };
    expect(billItemLabel(item, strings.en)).toEqual({ label: 'Adjustment', note: null });
    expect(billItemLabel(item, strings.bn).label).toBe('সমন্বয়');
  });
  it('labels rent plainly', () => {
    expect(billItemLabel({ kind: 'rent', amount: 1 }, strings.en)).toEqual({ label: 'Rent', note: null });
  });
});

describe('billStatus', () => {
  const bill = (owed: number) => ({ total: 100000, paid: 100000 - owed, owed }) as BillData;
  it('is paid when nothing is owed', () => expect(billStatus(bill(0))).toBe('paid'));
  it('is advance when owed is negative', () => expect(billStatus(bill(-5000))).toBe('advance'));
  it('is due when owed is positive, including a part-paid bill', () => {
    expect(billStatus(bill(100000))).toBe('due');
    expect(billStatus(bill(40000))).toBe('due');
  });
});

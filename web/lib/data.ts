import type { Channel } from './claim';
import { getBill as getDemoBill, getReceipt as getDemoReceipt } from './demo-data';
import { getSupabaseClient } from './supabase';

export type BillItem = {
  kind: 'rent' | 'serviceCharge' | 'adjustment';
  /** Poisha. A discount is a negative adjustment. */
  amount: number;
  note?: string | null;
};

export type BillData = {
  token: string;
  unit: string;
  building: string;
  /** First day of the billed month, ISO date. */
  period: string;
  dueDate: string;
  items: BillItem[];
  total: number;
  /** Poisha still unpaid on this bill. Negative reads as an advance. */
  owed: number;
  channels: { channel: Exclude<Channel, 'cash'>; account: string }[];
  hasPendingClaim: boolean;
};

export type ReceiptData = {
  number: string;
  unit: string;
  building: string;
  amount: number;
  paidOn: string;
  channel: Channel;
  trxId: string;
  remaining: number;
};

export async function getBill(token: string): Promise<BillData | null> {
  const supabase = getSupabaseClient();
  if (!supabase) {
    const demo = getDemoBill(token);
    return demo ? { ...demo, token, owed: demo.total, hasPendingClaim: false } : null;
  }

  const { data, error } = await supabase.rpc('get_bill_by_token', { p_token: token });
  if (error || !data) return null;

  const row = Array.isArray(data) ? data[0] : data;
  if (!row) return null;

  return {
    token: row.token,
    unit: row.unit,
    building: row.building,
    period: row.period,
    dueDate: row.due_date,
    items: (row.items ?? []).map((i: BillItem) => ({
      kind: i.kind,
      amount: Number(i.amount),
      note: i.note ?? null,
    })),
    total: Number(row.total),
    owed: Number(row.owed ?? row.total),
    channels: row.channels ?? [],
    hasPendingClaim: Boolean(row.has_pending_claim),
  };
}

/** Receipts exist only for confirmed payments. */
export async function getReceipt(token: string): Promise<ReceiptData | null> {
  const supabase = getSupabaseClient();
  if (!supabase) {
    return getDemoReceipt(token);
  }

  const { data, error } = await supabase.rpc('get_receipt_by_token', { p_token: token });
  if (error || !data) return null;

  const row = Array.isArray(data) ? data[0] : data;
  if (!row) return null;

  return {
    number: row.number,
    unit: row.unit,
    building: row.building,
    amount: Number(row.amount),
    paidOn: row.paid_on,
    channel: row.channel,
    trxId: row.trx_id,
    remaining: Number(row.remaining),
  };
}

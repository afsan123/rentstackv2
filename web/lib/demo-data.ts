import type { Channel } from './claim';

export type DemoBill = {
  unit: string;
  building: string;
  /** First day of the billed month, ISO date. */
  period: string;
  dueDate: string;
  items: { kind: 'rent' | 'serviceCharge'; amount: number }[];
  total: number;
  channels: { channel: Exclude<Channel, 'cash'>; account: string }[];
};

export type DemoReceipt = {
  number: string;
  unit: string;
  building: string;
  amount: number;
  paidOn: string;
  channel: Channel;
  trxId: string;
  remaining: number;
};

// Real links are signed and expire; these two tokens stand in for them.
const bills = new Map<string, DemoBill>([
  [
    'demo',
    {
      unit: '4B',
      building: 'Rahman Villa',
      period: '2026-12-01',
      dueDate: '2027-01-05',
      items: [
        { kind: 'rent', amount: 2800000 },
        { kind: 'serviceCharge', amount: 50000 },
      ],
      total: 2850000,
      channels: [
        { channel: 'bkash', account: '01712-000111' },
        { channel: 'nagad', account: '01812-000222' },
        { channel: 'bank', account: 'City Bank 1102 3345 6789' },
      ],
    },
  ],
]);

const receipts = new Map<string, DemoReceipt>([
  [
    'demo-paid',
    {
      number: 'RS-2026-0007',
      unit: '4B',
      building: 'Rahman Villa',
      amount: 2850000,
      paidOn: '2026-12-03',
      channel: 'bkash',
      trxId: 'BFK7Q2M9XA',
      remaining: 0,
    },
  ],
]);

export const getBill = (token: string): DemoBill | null => bills.get(token) ?? null;

/** Receipts exist only for confirmed payments. */
export const getReceipt = (token: string): DemoReceipt | null => receipts.get(token) ?? null;

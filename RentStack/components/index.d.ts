import type * as React from 'react';

export type Status = 'paid' | 'confirmed' | 'due' | 'partial' | 'waiting' | 'overdue' | 'notmatched' | 'vacant' | 'info';
export type Lang = 'en' | 'bn';
export type Digits = 'latin' | 'bangla';

export interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  /** One `primary` per screen. Default `quiet`. */
  variant?: 'primary' | 'quiet' | 'text' | 'danger';
  /** Full width, for sticky bottom actions on phones. */
  block?: boolean;
}
export declare function Button(props: ButtonProps): React.ReactElement;

export interface StatusChipProps {
  status: Status;
  lang?: Lang;
  /** Short qualifier, e.g. "12 days" or "5 Jan". */
  detail?: string;
  children?: React.ReactNode;
}
export declare function StatusChip(props: StatusChipProps): React.ReactElement;

export interface AmountTextProps {
  /** Integer poisha. 12500000 = ৳ 1,25,000. Negative = advance. */
  value: number;
  size?: 'hero' | 'title' | 'body';
  digits?: Digits;
  lang?: Lang;
}
export declare function AmountText(props: AmountTextProps): React.ReactElement;

export interface BillCardProps {
  unit: string;
  tenant?: string;
  period: string;
  /** Poisha still owed (or total when paid). */
  amount: number;
  status: Status;
  statusDetail?: string;
  lang?: Lang;
  digits?: Digits;
}
export declare function BillCard(props: BillCardProps): React.ReactElement;

export interface ConfirmRowProps {
  unit: string;
  tenant: string;
  channel: string;
  trxId: string;
  time: string;
  /** Claimed amount, poisha. */
  amount: number;
  /** Bill total, poisha; shows the remaining-due note when larger than amount. */
  billAmount?: number;
}
export declare function ConfirmRow(props: ConfirmRowProps): React.ReactElement;

export interface ReceiptCardProps {
  unit: string;
  building: string;
  amount: number;
  number: string;
  paidOn: string;
  channel: string;
  trxId: string;
  /** Balance after this payment, poisha. Negative = advance. */
  remaining?: number;
}
export declare function ReceiptCard(props: ReceiptCardProps): React.ReactElement;

export interface UnitGridProps {
  /** Top floor first. */
  floors: { label: string; units: { code: string; status: Status }[] }[];
  lang?: Lang;
  label?: string;
}
export declare function UnitGrid(props: UnitGridProps): React.ReactElement;

export interface PhoneFieldProps {
  id?: string;
  label?: string;
  value?: string;
  help?: string;
  error?: string;
}
export declare function PhoneField(props: PhoneFieldProps): React.ReactElement;

export interface ClaimSheetProps {
  /** Prefilled amount due, poisha. */
  amount: number;
  channels?: string[];
  selected?: string;
  trxId?: string;
}
export declare function ClaimSheet(props: ClaimSheetProps): React.ReactElement;

export interface SyncBannerProps {
  state: 'offline' | 'failed' | 'synced';
  count?: number;
  last?: string;
}
export declare function SyncBanner(props: SyncBannerProps): React.ReactElement;

export declare function formatTaka(poisha: number, digits?: Digits): { text: string; negative: boolean };

declare global {
  interface Window {
    RentStack: {
      Button: typeof Button; StatusChip: typeof StatusChip; AmountText: typeof AmountText;
      BillCard: typeof BillCard; ConfirmRow: typeof ConfirmRow; ReceiptCard: typeof ReceiptCard;
      UnitGrid: typeof UnitGrid; PhoneField: typeof PhoneField; ClaimSheet: typeof ClaimSheet;
      SyncBanner: typeof SyncBanner; formatTaka: typeof formatTaka;
    };
  }
}

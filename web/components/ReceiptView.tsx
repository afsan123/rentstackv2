'use client';

import type { DemoReceipt } from '@/lib/demo-data';
import { formatTaka } from '@/lib/money';
import { formatDate } from '@/lib/strings';
import { Page } from './Page';

export function ReceiptView({ receipt }: { receipt: DemoReceipt }) {
  return (
    <Page>
      {(lang, t) => (
        <article className="rs-card rs-receipt">
          <div className="rs-receipt-head">
            <div>
              <div className="rs-bill-unit">{t.receipt} · {t.unit} {receipt.unit}</div>
              <div className="rs-muted">{receipt.building}</div>
            </div>
            <span className="rs-chip rs-tone-paid"><span aria-hidden="true">✓</span>{t.confirmed}</span>
          </div>
          <div className="rs-amount rs-amount-hero">{formatTaka(receipt.amount).text}</div>
          <dl className="rs-receipt-rows">
            {[
              [t.receiptNo, receipt.number],
              [t.paidOn, formatDate(receipt.paidOn, lang)],
              [t.channel, t[receipt.channel]],
              ['TrxID', receipt.trxId],
            ].map(([label, value]) => (
              <div key={label} className="rs-receipt-row">
                <dt className="rs-muted">{label}</dt>
                <dd>{value}</dd>
              </div>
            ))}
          </dl>
          <div className="rs-receipt-foot">
            <span className="rs-muted">{t.remaining}</span>
            <span className="rs-amount">{formatTaka(receipt.remaining).text}</span>
          </div>
        </article>
      )}
    </Page>
  );
}

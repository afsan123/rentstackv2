'use client';

import type { ReceiptData } from '@/lib/data';
import { formatTaka } from '@/lib/money';
import { receiptPdfUrl } from '@/lib/receipt-pdf';
import { formatDate } from '@/lib/strings';
import { Icon } from './Icon';
import { Page } from './Page';

export function ReceiptView({ receipt, token }: { receipt: ReceiptData; token: string }) {
  return (
    <Page>
      {(lang, t) => {
        const pdf = receiptPdfUrl(process.env.NEXT_PUBLIC_SUPABASE_URL, token, lang);
        const taka = (poisha: number) => formatTaka(poisha, lang === 'bn' ? 'bangla' : 'latin').text;
        return (
          <>
            <article className="rs-card rs-receipt">
              <div className="rs-receipt-head">
                <div>
                  <div className="rs-bill-unit">{t.receipt} · {t.unit} {receipt.unit}</div>
                  <div className="rs-muted">{receipt.building}</div>
                </div>
                <span className="rs-chip rs-tone-paid"><Icon name="check" />{t.confirmed}</span>
              </div>
              <div className="rs-amount rs-amount-hero">{taka(receipt.amount)}</div>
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
                <span className="rs-amount">{taka(receipt.remaining)}</span>
              </div>
            </article>
            {pdf && (
              <a className="rs-btn rs-btn-block" href={pdf} target="_blank" rel="noopener noreferrer">
                {t.downloadPdf}
              </a>
            )}
          </>
        );
      }}
    </Page>
  );
}

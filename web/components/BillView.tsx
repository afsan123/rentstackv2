'use client';

import { useState } from 'react';
import { validateClaim, type Channel, type ClaimField } from '@/lib/claim';
import { billStatus, type BillData } from '@/lib/data';
import { formatTaka } from '@/lib/money';
import { billItemLabel, formatDate, type Lang, type strings } from '@/lib/strings';
import { Icon } from './Icon';
import { Page } from './Page';

type T = (typeof strings)['en'];

export function BillView({ bill }: { bill: BillData }) {
  const [step, setStep] = useState<'bill' | 'claim' | 'waiting'>(
    bill.hasPendingClaim ? 'waiting' : 'bill',
  );
  return (
    <Page>
      {(lang, t) =>
        step === 'claim' ? (
          <ClaimForm bill={bill} t={t} onBack={() => setStep('bill')} onSent={() => setStep('waiting')} />
        ) : (
          <Bill bill={bill} lang={lang} t={t} waiting={step === 'waiting'} onPaid={() => setStep('claim')} />
        )
      }
    </Page>
  );
}

function Bill({ bill, lang, t, waiting, onPaid }: { bill: BillData; lang: Lang; t: T; waiting: boolean; onPaid: () => void }) {
  const [copied, setCopied] = useState('');
  const taka = (poisha: number) => formatTaka(poisha, lang === 'bn' ? 'bangla' : 'latin').text;
  const status = billStatus(bill);
  const copy = async (account: string) => {
    try {
      await navigator.clipboard.writeText(account);
      setCopied(account);
    } catch {
      // Clipboard can be blocked; the number is on screen to copy by hand.
    }
  };
  return (
    <>
      {/* Amount and due date come first. */}
      <section>
        <h1 className="rs-amount rs-amount-hero">{status === 'paid' ? t.paid : taka(bill.owed)}</h1>
        {status !== 'paid' && <p>{status === 'advance' ? t.advance : t.youOwe}</p>}
        <p className="rs-muted">
          {t.unit} {bill.unit} · {bill.building} · {t.dueBy} {formatDate(bill.dueDate, lang)}
        </p>
      </section>
      <span className={`rs-chip ${status === 'due' || waiting ? 'rs-tone-due' : 'rs-tone-paid'} chip-start`}>
        <Icon name={waiting ? 'hourglass' : status === 'due' ? 'clock' : 'check'} />
        {waiting ? t.waiting : status === 'due' ? t.due : status === 'paid' ? t.paid : t.advance}
      </span>
      <section className="rs-card rs-stack">
        {bill.items.map((item, i) => {
          const { label, note } = billItemLabel(item, t);
          return (
            <div key={`${item.kind}-${i}`} className="line">
              <span>
                {label}
                {note && <span className="rs-muted line-note">{note}</span>}
              </span>
              <span className="rs-amount">{taka(item.amount)}</span>
            </div>
          );
        })}
        <div className="line line-total">
          <span>{bill.total < 0 ? t.advance : t.total}</span>
          <span className="rs-amount">{taka(bill.total)}</span>
        </div>
        {bill.paid > 0 && (
          <div className="line">
            <span>{t.paid}</span>
            <span className="rs-amount">{taka(bill.paid)}</span>
          </div>
        )}
      </section>
      {waiting ? (
        <p role="status">{t.waitingNote}</p>
      ) : (
        <>
          <h2>{t.howToPay}</h2>
          <div className="accounts">
            {bill.channels.map((c) => (
              <div key={c.channel} className="account">
                <div>
                  <strong>{t[c.channel]}</strong>
                  <span>{c.account}</span>
                </div>
                <button type="button" className="rs-btn" onClick={() => copy(c.account)} aria-label={`${t.copy} ${t[c.channel]}`}>
                  {copied === c.account ? t.copied : t.copy}
                </button>
              </div>
            ))}
          </div>
          <button type="button" className="rs-btn rs-btn-primary rs-btn-block" onClick={onPaid}>
            {t.iHavePaid}
          </button>
        </>
      )}
    </>
  );
}

function ClaimForm({ bill, t, onBack, onSent }: { bill: BillData; t: T; onBack: () => void; onSent: () => void }) {
  const [channel, setChannel] = useState<Channel>('bkash');
  const [trx, setTrx] = useState('');
  const [paidTo, setPaidTo] = useState('');
  const [amount, setAmount] = useState(formatTaka(bill.owed > 0 ? bill.owed : bill.total).text.slice(2));
  const [errors, setErrors] = useState<ClaimField[]>([]);
  const [submitting, setSubmitting] = useState(false);
  const [submitError, setSubmitError] = useState<string | null>(null);
  const channels: Channel[] = [...bill.channels.map((c) => c.channel), 'cash'];

  const submit = async (e: React.FormEvent) => {
    e.preventDefault();
    const result = validateClaim(channel, trx, amount, paidTo);
    if (!result.ok) {
      setErrors(result.errors);
      return;
    }
    setErrors([]);
    setSubmitError(null);
    setSubmitting(true);
    try {
      const res = await fetch('/api/claims', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ token: bill.token, channel, trx, amount, paidTo }),
      });
      if (!res.ok) {
        const payload = await res.json().catch(() => ({}));
        setSubmitError(typeof payload.error === 'string' ? payload.error : 'Failed to submit claim');
        return;
      }
      onSent();
    } catch {
      setSubmitError('Network error. Please try again.');
    } finally {
      setSubmitting(false);
    }
  };

  const field = (id: ClaimField, label: string, value: string, set: (v: string) => void, error: string, numeric = false) => (
    <div className="rs-field">
      <label className="rs-label" htmlFor={id}>{label}</label>
      <input
        id={id}
        className="rs-input"
        value={value}
        onChange={(e) => set(e.target.value)}
        inputMode={numeric ? 'decimal' : 'text'}
        autoCapitalize={id === 'trx' ? 'characters' : undefined}
        aria-invalid={errors.includes(id)}
        aria-describedby={errors.includes(id) ? `${id}-error` : undefined}
      />
      {errors.includes(id) && <div id={`${id}-error`} className="rs-help rs-error" role="alert">{error}</div>}
    </div>
  );

  return (
    <form className="rs-sheet" onSubmit={submit} noValidate>
      <h2>{t.iHavePaid}</h2>
      <p className="rs-muted">{t.claimIntro}</p>
      <div className="rs-label">{t.paidWith}</div>
      <div className="rs-segment" role="radiogroup" aria-label={t.paidWith}>
        {channels.map((c) => (
          <button
            key={c}
            type="button"
            role="radio"
            aria-checked={c === channel}
            className={`rs-seg ${c === channel ? 'rs-seg-on' : ''}`}
            onClick={() => { setChannel(c); setErrors([]); }}
          >
            {t[c]}
          </button>
        ))}
      </div>
      {channel === 'cash'
        ? field('paidTo', t.paidTo, paidTo, setPaidTo, t.errPaidTo)
        : field('trx', t.trx, trx, setTrx, t.errTrx)}
      {field('amount', t.amount, amount, setAmount, t.errAmount, true)}
      {submitError && <div className="rs-help rs-error" role="alert">{submitError}</div>}
      <button type="submit" className="rs-btn rs-btn-primary rs-btn-block" disabled={submitting}>{t.submit}</button>
      <button type="button" className="rs-btn rs-btn-text" onClick={onBack}>{t.back}</button>
    </form>
  );
}

'use client';

import { useState } from 'react';
import { validateClaim, type Channel, type ClaimField } from '@/lib/claim';
import type { DemoBill } from '@/lib/demo-data';
import { formatTaka } from '@/lib/money';
import { formatDate, type Lang, type strings } from '@/lib/strings';
import { Icon } from './Icon';
import { Page } from './Page';

type T = (typeof strings)['en'];

export function BillView({ bill }: { bill: DemoBill }) {
  const [step, setStep] = useState<'bill' | 'claim' | 'waiting'>('bill');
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

function Bill({ bill, lang, t, waiting, onPaid }: { bill: DemoBill; lang: Lang; t: T; waiting: boolean; onPaid: () => void }) {
  const [copied, setCopied] = useState('');
  const taka = (poisha: number) => formatTaka(poisha, lang === 'bn' ? 'bangla' : 'latin').text;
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
        <h1 className="rs-amount rs-amount-hero">{taka(bill.total)}</h1>
        <p>{t.youOwe}</p>
        <p className="rs-muted">
          {t.unit} {bill.unit} · {bill.building} · {t.dueBy} {formatDate(bill.dueDate, lang)}
        </p>
      </section>
      <span className="rs-chip rs-tone-due chip-start">
        <Icon name={waiting ? 'hourglass' : 'clock'} />
        {waiting ? t.waiting : t.due}
      </span>
      <section className="rs-card rs-stack">
        {bill.items.map((item) => (
          <div key={item.kind} className="line">
            <span>{t[item.kind]}</span>
            <span className="rs-amount">{taka(item.amount)}</span>
          </div>
        ))}
        <div className="line line-total">
          <span>{t.total}</span>
          <span className="rs-amount">{taka(bill.total)}</span>
        </div>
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
            <Icon name="check" />
            {t.iHavePaid}
          </button>
        </>
      )}
    </>
  );
}

function ClaimForm({ bill, t, onBack, onSent }: { bill: DemoBill; t: T; onBack: () => void; onSent: () => void }) {
  const [channel, setChannel] = useState<Channel>('bkash');
  const [trx, setTrx] = useState('');
  const [paidTo, setPaidTo] = useState('');
  const [amount, setAmount] = useState(formatTaka(bill.total).text.slice(2));
  const [errors, setErrors] = useState<ClaimField[]>([]);
  const channels: Channel[] = [...bill.channels.map((c) => c.channel), 'cash'];

  const submit = (e: React.FormEvent) => {
    e.preventDefault();
    const result = validateClaim(channel, trx, amount, paidTo);
    if (result.ok) onSent();
    else setErrors(result.errors);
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
      <button type="submit" className="rs-btn rs-btn-primary rs-btn-block">
        <Icon name="check" />
        {t.submit}
      </button>
      <button type="button" className="rs-btn rs-btn-text" onClick={onBack}>{t.back}</button>
    </form>
  );
}

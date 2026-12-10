const BANGLA = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];

export type DigitStyle = 'latin' | 'bangla';

export const toBanglaDigits = (s: string) => s.replace(/[0-9]/g, (d) => BANGLA[Number(d)]);
export const toLatinDigits = (s: string) => s.replace(/[০-৯]/g, (d) => String(BANGLA.indexOf(d)));

/** Integer poisha to "৳ 1,25,000". The sign is returned separately: a negative balance is an advance. */
export function formatTaka(poisha: number, digits: DigitStyle = 'latin') {
  const abs = Math.abs(poisha);
  const paisa = abs % 100;
  const taka = String(Math.floor(abs / 100));
  let grouped = taka;
  if (taka.length > 3) {
    grouped = `${taka.slice(0, -3).replace(/\B(?=(\d{2})+(?!\d))/g, ',')},${taka.slice(-3)}`;
  }
  const out = grouped + (paisa ? `.${String(paisa).padStart(2, '0')}` : '');
  return { text: `৳ ${digits === 'bangla' ? toBanglaDigits(out) : out}`, negative: poisha < 0 };
}

export function parseTaka(input: string): number | null {
  const clean = toLatinDigits(input).replace(/[৳,\s]/g, '');
  const m = /^(\d{1,10})(?:\.(\d{1,2}))?$/.exec(clean);
  return m ? Number(m[1]) * 100 + Number((m[2] ?? '').padEnd(2, '0')) : null;
}

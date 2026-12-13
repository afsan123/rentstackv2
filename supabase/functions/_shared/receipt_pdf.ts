// The PDF receipt. Bangla needs a real shaping engine: conjuncts (ক্ষ, শ্রী),
// vowel signs placed before or around a consonant (কি, কো), the nukta under
// য় and ড় and mark positions all come from the font's GSUB and GPOS tables.
// PDF libraries that embed the font and write plain advances get these wrong,
// and fontkit's Bengali shaper picks the wrong form of ে after the first
// syllable of a word. So the text is shaped with HarfBuzz (harfbuzzjs, the same
// engine browsers and Android use) and every glyph is drawn as a vector
// outline at the shaped position. The result is exact and needs no font in the
// viewer. (It is not selectable text; the receipt number and amount are also
// on the page as large figures.)
import {
  appendBezierCurve,
  closePath,
  fill,
  lineTo,
  moveTo,
  PDFDocument,
  popGraphicsState,
  pushGraphicsState,
  rgb,
  setFillingColor,
} from 'npm:pdf-lib@1.17.1';
import * as hb from 'npm:harfbuzzjs@1.6.4';

export type ReceiptPdfData = {
  number: string;
  unit: string;
  building: string;
  /** Poisha. */
  amount: number;
  /** ISO date, yyyy-mm-dd. */
  paidOn: string;
  channel: 'bkash' | 'nagad' | 'rocket' | 'bank' | 'cash';
  trxId?: string | null;
  /** Poisha still owed on the bill; negative is an advance. */
  remaining: number;
  lang: 'bn' | 'en';
  /** A void receipt is stamped so it cannot be mistaken for a live one. */
  voided?: boolean;
};

export type Fonts = {
  bengali: Uint8Array;
  bengaliBold: Uint8Array;
  latin: Uint8Array;
};

const BANGLA_DIGITS = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
const toBangla = (s: string) => s.replace(/[0-9]/g, (d) => BANGLA_DIGITS[Number(d)]);

/** Integer poisha to "৳ 1,25,000" (lakh grouping). Never goes through a float. */
export function takaText(poisha: number, lang: 'bn' | 'en'): string {
  const abs = Math.abs(poisha);
  const paisa = abs % 100;
  const taka = String(Math.floor(abs / 100));
  const grouped = taka.length > 3
    ? `${taka.slice(0, -3).replace(/\B(?=(\d{2})+(?!\d))/g, ',')},${taka.slice(-3)}`
    : taka;
  const out = grouped + (paisa ? `.${String(paisa).padStart(2, '0')}` : '');
  return `৳ ${lang === 'bn' ? toBangla(out) : out}`;
}

const MONTHS_EN = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];
const MONTHS_BN = ['জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন', 'জুলাই', 'আগস্ট',
  'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'];

export function dateText(iso: string, lang: 'bn' | 'en'): string {
  const m = /^(\d{4})-(\d{2})-(\d{2})/.exec(iso);
  if (!m) return iso;
  const day = String(Number(m[3]));
  const month = (lang === 'bn' ? MONTHS_BN : MONTHS_EN)[Number(m[2]) - 1];
  const out = `${day} ${month} ${m[1]}`;
  return lang === 'bn' ? toBangla(out) : out;
}

const S = {
  en: {
    receipt: 'Receipt', no: 'Receipt no.', unit: 'Unit', paidOn: 'Date', channel: 'Paid with',
    trx: 'TrxID', received: 'Amount received', remaining: 'Still due', advance: 'Advance',
    note: 'This receipt confirms the owner has received this payment. RentStack does not hold or move rent.',
    voided: 'VOID',
    bkash: 'bKash', nagad: 'Nagad', rocket: 'Rocket', bank: 'Bank', cash: 'Cash',
  },
  bn: {
    receipt: 'রসিদ', no: 'রসিদ নং', unit: 'ইউনিট', paidOn: 'তারিখ', channel: 'যেভাবে দিয়েছেন',
    trx: 'TrxID', received: 'গৃহীত টাকা', remaining: 'এখনও বাকি', advance: 'অগ্রিম',
    note: 'এই রসিদ নিশ্চিত করে যে মালিক পেমেন্টটি পেয়েছেন। RentStack ভাড়ার টাকা রাখে না বা পাঠায় না।',
    voided: 'বাতিল',
    bkash: 'bKash', nagad: 'Nagad', rocket: 'Rocket', bank: 'ব্যাংক', cash: 'নগদ টাকা',
  },
} as const;

// The Bengali block, the joiners that shape conjuncts, and the danda (।).
const isBengali = (cp: number) =>
  (cp >= 0x0980 && cp <= 0x09ff) || cp === 0x200c || cp === 0x200d || cp === 0x0964 || cp === 0x0965;

/** Splits text into runs that each belong to one font. Text is first put in
 * NFC, so every spelling of a letter reaches the shaper the same way. A space
 * stays with the run before it, so a word is never cut; other punctuation is
 * Latin, because the Bengali font has none. */
export function runsOf(input: string): { bengali: boolean; text: string }[] {
  const runs: { bengali: boolean; text: string }[] = [];
  for (const ch of input.normalize('NFC')) {
    const cp = ch.codePointAt(0)!;
    const space = /\s/.test(ch);
    const punct = /[.,:;()\-/·]/.test(ch);
    const bengali = !punct && isBengali(cp);
    const last = runs[runs.length - 1];
    if (last && (space || last.bengali === bengali)) last.text += ch;
    else runs.push({ bengali, text: ch });
  }
  return runs;
}

type PathCommand = { command: string; args: number[] };

/** A font ready for shaping, with its outlines parsed once per glyph. */
export type HbFont = {
  font: hb.Font;
  upem: number;
  outlines: Map<number, PathCommand[]>;
};

type Shaped = {
  glyphs: number[];
  /** Glyph names, for tests. */
  names: string[];
  positions: { xAdvance: number; xOffset: number; yOffset: number }[];
  width: number;
  unitsPerEm: number;
};

export function openFont(bytes: Uint8Array): HbFont {
  const face = new hb.Face(new hb.Blob(bytes));
  return { font: new hb.Font(face), upem: face.upem, outlines: new Map() };
}

/** Shapes one run with HarfBuzz. */
export function shape(f: HbFont, text: string): Shaped {
  const buffer = new hb.Buffer();
  buffer.addText(text);
  buffer.guessSegmentProperties();
  hb.shape(f.font, buffer);
  const infos = buffer.getGlyphInfos();
  const raw = buffer.getGlyphPositions();
  const glyphs = infos.map((i) => i.codepoint);
  const positions = raw.map((p) => ({ xAdvance: p.xAdvance, xOffset: p.xOffset, yOffset: p.yOffset }));
  let width = 0;
  for (const p of positions) width += p.xAdvance;
  return {
    glyphs,
    names: glyphs.map((g) => f.font.glyphName(g)),
    positions,
    width,
    unitsPerEm: f.upem,
  };
}

/** A glyph's outline: M, L, Q, C and Z with absolute coordinates, y up. */
function outline(f: HbFont, gid: number): PathCommand[] {
  let cached = f.outlines.get(gid);
  if (!cached) {
    const names: Record<string, string> = {
      M: 'moveTo', L: 'lineTo', Q: 'quadraticCurveTo', C: 'bezierCurveTo', Z: 'closePath',
    };
    cached = [];
    for (const m of f.font.glyphToPath(gid).matchAll(/([MLQCZ])([^MLQCZ]*)/g)) {
      const args = (m[2].match(/-?\d*\.?\d+(?:e-?\d+)?/g) ?? []).map(Number);
      cached.push({ command: names[m[1]], args });
    }
    f.outlines.set(gid, cached);
  }
  return cached;
}

type Loaded = { bengali: HbFont; bengaliBold: HbFont; latin: HbFont };

export function loadFonts(f: Fonts): Loaded {
  return { bengali: openFont(f.bengali), bengaliBold: openFont(f.bengaliBold), latin: openFont(f.latin) };
}

function widthOf(fonts: Loaded, text: string, size: number, bold: boolean): number {
  let w = 0;
  for (const r of runsOf(text)) {
    const s = shape(r.bengali ? (bold ? fonts.bengaliBold : fonts.bengali) : fonts.latin, r.text);
    w += (s.width / s.unitsPerEm) * size;
  }
  return w;
}

// deno-lint-ignore no-explicit-any
type Page = any;

/** Fills one outline at (ox, oy): font units times k. pdf-lib's own SVG
 * reader is not used, because its parser keeps state between paths. Quadratic
 * curves are raised to cubic. */
function fillGlyph(
  page: Page, path: PathCommand[], ox: number, oy: number, k: number, color: [number, number, number],
) {
  if (path.length === 0) return;
  const ops = [pushGraphicsState(), setFillingColor(rgb(color[0], color[1], color[2]))];
  let cx = 0;
  let cy = 0;
  const X = (x: number) => ox + x * k;
  const Y = (y: number) => oy + y * k;
  for (const { command, args: a } of path) {
    if (command === 'moveTo') {
      ops.push(moveTo(X(a[0]), Y(a[1])));
      [cx, cy] = [a[0], a[1]];
    } else if (command === 'lineTo') {
      ops.push(lineTo(X(a[0]), Y(a[1])));
      [cx, cy] = [a[0], a[1]];
    } else if (command === 'quadraticCurveTo') {
      const [qx, qy, x, y] = a;
      ops.push(appendBezierCurve(
        X(cx + (2 / 3) * (qx - cx)), Y(cy + (2 / 3) * (qy - cy)),
        X(x + (2 / 3) * (qx - x)), Y(y + (2 / 3) * (qy - y)),
        X(x), Y(y),
      ));
      [cx, cy] = [x, y];
    } else if (command === 'bezierCurveTo') {
      ops.push(appendBezierCurve(X(a[0]), Y(a[1]), X(a[2]), Y(a[3]), X(a[4]), Y(a[5])));
      [cx, cy] = [a[4], a[5]];
    } else if (command === 'closePath') {
      ops.push(closePath());
    }
  }
  ops.push(fill(), popGraphicsState());
  page.pushOperators(...ops);
}

function draw(
  page: Page, fonts: Loaded, text: string, x: number, y: number, size: number,
  opts: { bold?: boolean; color?: [number, number, number]; align?: 'left' | 'right' | 'center'; width?: number } = {},
) {
  const total = widthOf(fonts, text, size, !!opts.bold);
  let pen = x;
  if (opts.align === 'right') pen = x - total;
  if (opts.align === 'center') pen = x - total / 2;
  const [r, g, b] = opts.color ?? [0, 0, 0];
  for (const run of runsOf(text)) {
    const font = run.bengali ? (opts.bold ? fonts.bengaliBold : fonts.bengali) : fonts.latin;
    const s = shape(font, run.text);
    const k = size / s.unitsPerEm;
    let adv = 0;
    s.glyphs.forEach((gid, i) => {
      // Glyph 0 is the font's empty box: a character it cannot draw. Fail loudly
      // rather than hand a tenant a receipt with a box in it.
      if (gid === 0) throw new Error(`receipt: no glyph for a character in ${JSON.stringify(run.text)}`);
      const pos = s.positions[i];
      fillGlyph(page, outline(font, gid), pen + (adv + pos.xOffset) * k, y + pos.yOffset * k, k, [r, g, b]);
      adv += pos.xAdvance;
    });
    pen += s.width * k;
  }
}

/** Wraps a long note onto lines no wider than [max] points. Breaks at spaces. */
export function wrap(fonts: Loaded, text: string, size: number, max: number): string[] {
  const lines: string[] = [];
  let line = '';
  for (const word of text.split(' ')) {
    const next = line ? `${line} ${word}` : word;
    if (line && widthOf(fonts, next, size, false) > max) {
      lines.push(line);
      line = word;
    } else line = next;
  }
  if (line) lines.push(line);
  return lines;
}

/** A5 portrait receipt. Colours are print-safe greys plus one green; a void
 * receipt carries a red VOID stamp. */
export async function renderReceiptPdf(data: ReceiptPdfData, fontFiles: Fonts): Promise<Uint8Array> {
  const t = S[data.lang];
  const fonts = loadFonts(fontFiles);
  const doc = await PDFDocument.create();
  doc.setTitle(`${t.receipt} ${data.number}`);
  doc.setProducer('RentStack');
  const W = 420;
  const H = 595;
  const page = doc.addPage([W, H]);
  const M = 36;
  const GREEN: [number, number, number] = [0.07, 0.45, 0.28];
  const GREY: [number, number, number] = [0.4, 0.4, 0.4];

  draw(page, fonts, 'RentStack', M, H - 52, 14, { bold: true, color: GREEN });
  draw(page, fonts, t.receipt, M, H - 92, 28, { bold: true });
  draw(page, fonts, data.number, W - M, H - 92, 16, { align: 'right', color: GREY });

  draw(page, fonts, t.received, M, H - 150, 12, { color: GREY });
  draw(page, fonts, takaText(data.amount, data.lang), M, H - 186, 34, { bold: true, color: GREEN });

  const rows: [string, string][] = [
    [t.unit, `${data.unit} · ${data.building}`],
    [t.paidOn, dateText(data.paidOn, data.lang)],
    [t.channel, t[data.channel]],
  ];
  if (data.trxId) rows.push([t.trx, data.trxId]);
  rows.push([data.remaining < 0 ? t.advance : t.remaining, takaText(Math.abs(data.remaining), data.lang)]);

  let y = H - 240;
  for (const [label, value] of rows) {
    draw(page, fonts, label, M, y, 12, { color: GREY });
    draw(page, fonts, value, W - M, y, 14, { align: 'right' });
    page.drawLine({
      start: { x: M, y: y - 12 }, end: { x: W - M, y: y - 12 },
      thickness: 0.5, color: rgb(0.85, 0.85, 0.85),
    });
    y -= 40;
  }

  let ny = y - 10;
  for (const line of wrap(fonts, t.note, 10, W - 2 * M)) {
    draw(page, fonts, line, M, ny, 10, { color: GREY });
    ny -= 16;
  }

  if (data.voided) {
    draw(page, fonts, t.voided, W / 2, H / 2, 72, { bold: true, color: [0.8, 0.1, 0.1], align: 'center' });
  }
  return await doc.save();
}

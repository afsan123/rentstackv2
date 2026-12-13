import { assert, assertEquals, assertRejects } from '@std/assert';
import { PDFDocument } from 'npm:pdf-lib@1.17.1';
import {
  dateText,
  type Fonts,
  loadFonts,
  type ReceiptPdfData,
  renderReceiptPdf,
  runsOf,
  shape,
  takaText,
} from './receipt_pdf.ts';

const dir = new URL('./fonts/', import.meta.url);
const read = (n: string) => Deno.readFile(new URL(n, dir));
const fonts: Fonts = {
  bengali: await read('NotoSansBengali-Regular.ttf'),
  bengaliBold: await read('NotoSansBengali-Bold.ttf'),
  latin: await read('NotoSans-Regular.ttf'),
};
const loaded = loadFonts(fonts);

const receipt: ReceiptPdfData = {
  number: 'R-000001',
  unit: '৪বি',
  building: 'রহমান ভিলা',
  amount: 12500050,
  paidOn: '2026-12-09',
  channel: 'bkash',
  trxId: 'BK9X2K7LQ',
  remaining: -250000,
  lang: 'bn',
};

Deno.test('taka: lakh grouping, Bangla digits, poisha only when there are some', () => {
  assertEquals(takaText(12500000, 'en'), '৳ 1,25,000');
  assertEquals(takaText(12500050, 'bn'), '৳ ১,২৫,০০০.৫০');
  assertEquals(takaText(99900, 'en'), '৳ 999');
  assertEquals(takaText(100000, 'en'), '৳ 1,000');
  assertEquals(takaText(0, 'bn'), '৳ ০');
  assertEquals(takaText(-500000, 'en'), '৳ 5,000');
});

Deno.test('dates read in the reader\'s language', () => {
  assertEquals(dateText('2026-12-09', 'en'), '9 December 2026');
  assertEquals(dateText('2026-12-09', 'bn'), '৯ ডিসেম্বর ২০২৬');
});

Deno.test('runs: Bangla and Latin split, a space stays with its word, punctuation is Latin', () => {
  assertEquals(runsOf('RentStack ভাড়ার, টাকা'), [
    { bengali: false, text: 'RentStack ' },
    { bengali: true, text: 'ভাড়ার' },
    { bengali: false, text: ', ' },
    { bengali: true, text: 'টাকা' },
  ]);
  // The danda is Bangla punctuation, so it belongs to the Bengali font.
  assertEquals(runsOf('না।'), [{ bengali: true, text: 'না।' }]);
});

// The gate: conjuncts, vowel signs and marks come out of the shaper the way
// HarfBuzz (and so Android and the browsers) shapes them with this font.
Deno.test('shaping: ক্ষ is one conjunct glyph', () => {
  assertEquals(shape(loaded.bengali, 'ক্ষ').names, ['k_ssa-beng']);
  assertEquals(shape(loaded.bengali, 'জ্ঞ').names, ['j_nya-beng']);
});

Deno.test('shaping: the vowel sign কি is placed before the consonant', () => {
  assertEquals(shape(loaded.bengali, 'কি').names, ['iMatra-beng', 'ka-beng']);
  assertEquals(shape(loaded.bengali, 'কো').names.slice(0, 1), ['eMatra-beng.init']);
});

Deno.test('shaping: শ্রী keeps its half form, ra-phala and long ī', () => {
  assertEquals(shape(loaded.bengali, 'শ্রী').names, [
    'sh-beng.half2', 'raphala-beng.alt02', 'iiMatra-beng',
  ]);
});

Deno.test('shaping: পেয়েছেন has the right ে forms and the nukta under য়', () => {
  const s = shape(loaded.bengali, 'পেয়েছেন');
  assertEquals(s.names, [
    'eMatra-beng.long.init', 'pa-beng', 'eMatra-beng', 'ya-beng', 'nukta-beng',
    'eMatra-beng', 'cha-beng', 'na-beng',
  ]);
  const nukta = s.positions[4];
  assertEquals(nukta.xAdvance, 0);
  assert(nukta.yOffset > 0 || nukta.xOffset !== 0, 'the nukta is placed by the font, not left on the baseline');
});

Deno.test('shaping: precomposed and decomposed য় shape the same', () => {
  assertEquals(
    shape(loaded.bengali, 'য়'.normalize('NFC')).names,
    shape(loaded.bengali, 'য়').names,
  );
});

Deno.test('a Bangla receipt renders as one valid page', async () => {
  const bytes = await renderReceiptPdf(receipt, fonts);
  assertEquals(new TextDecoder().decode(bytes.slice(0, 5)), '%PDF-');
  const doc = await PDFDocument.load(bytes);
  assertEquals(doc.getPageCount(), 1);
});

Deno.test('every channel, both languages, advance and void all render', async () => {
  for (const lang of ['bn', 'en'] as const) {
    for (const channel of ['bkash', 'nagad', 'rocket', 'bank', 'cash'] as const) {
      const bytes = await renderReceiptPdf(
        { ...receipt, lang, channel, trxId: channel === 'cash' ? null : 'T1', voided: channel === 'bank' },
        fonts,
      );
      assert(bytes.length > 1000);
    }
  }
});

Deno.test('a character no font can draw fails loudly instead of printing a box', async () => {
  await assertRejects(
    () => renderReceiptPdf({ ...receipt, building: '🏠 Villa' }, fonts),
    Error,
    'no glyph',
  );
});

Deno.test('a void receipt differs from a live one', async () => {
  const live = await renderReceiptPdf(receipt, fonts);
  const voided = await renderReceiptPdf({ ...receipt, voided: true }, fonts);
  assert(voided.length !== live.length);
});

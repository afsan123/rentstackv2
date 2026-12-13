import { assert, assertEquals } from '@std/assert';
import type { Fonts } from './receipt_pdf.ts';
import { type Deps, handleReceiptRequest, type ReceiptRow } from './receipt_handler.ts';

const dir = new URL('./fonts/', import.meta.url);
const read = (n: string) => Deno.readFile(new URL(n, dir));
const fonts: Fonts = {
  bengali: await read('NotoSansBengali-Regular.ttf'),
  bengaliBold: await read('NotoSansBengali-Bold.ttf'),
  latin: await read('NotoSans-Regular.ttf'),
};

const row = (number: string): ReceiptRow => ({
  number, unit: '4B', building: 'Rahman Villa', amount: '500000', paid_on: '2026-12-09',
  channel: 'bkash', trx_id: 'T1', remaining: '0',
});
const TOKEN = 'a'.repeat(64);
const ID = '11111111-1111-4111-8111-111111111111';

function deps(over: Partial<Deps> = {}): Deps & { calls: string[] } {
  const calls: string[] = [];
  return {
    calls,
    fonts,
    byToken: (t) => {
      calls.push('token');
      return Promise.resolve(t === TOKEN ? [row('R-000002'), row('R-000001')] : []);
    },
    byId: (id, jwt) => {
      calls.push('id');
      return Promise.resolve(id === ID && jwt === 'good' ? [row('R-000007')] : []);
    },
    ...over,
  };
}
const get = (q: string, headers: HeadersInit = {}) =>
  new Request(`https://x.test/receipt-pdf?${q}`, { headers });

Deno.test('a good link returns the newest receipt as a PDF', async () => {
  const res = await handleReceiptRequest(get(`token=${TOKEN}`), deps());
  assertEquals(res.status, 200);
  assertEquals(res.headers.get('Content-Type'), 'application/pdf');
  assertEquals(res.headers.get('Content-Disposition'), 'inline; filename="receipt-R-000002.pdf"');
  assertEquals(res.headers.get('Cache-Control'), 'no-store');
  assertEquals(new TextDecoder().decode((await res.bytes()).slice(0, 5)), '%PDF-');
});

Deno.test('?number picks an older receipt of the bill', async () => {
  const res = await handleReceiptRequest(get(`token=${TOKEN}&number=R-000001&lang=en`), deps());
  assertEquals(res.headers.get('Content-Disposition'), 'inline; filename="receipt-R-000001.pdf"');
});

Deno.test('every way of not finding a receipt is the same 404', async () => {
  const d = deps();
  const bodies = new Set<string>();
  for (
    const req of [
      get(`token=${'b'.repeat(64)}`), // unknown token
      get('token=abc'), // malformed
      get(`token=${TOKEN}&number=R-999999`), // no such number
      get(`receipt=${ID}`), // no Authorization
      get(`receipt=${ID}`, { Authorization: 'Bearer bad' }), // not allowed
      get('receipt=not-a-uuid', { Authorization: 'Bearer good' }),
      get(''), // nothing asked for
    ]
  ) {
    const res = await handleReceiptRequest(req, d);
    assertEquals(res.status, 404);
    bodies.add(await res.text());
  }
  assertEquals([...bodies], ['{"error":"not_found"}']);
});

Deno.test('a malformed token never reaches the database', async () => {
  const d = deps();
  await handleReceiptRequest(get('token=abc'), d);
  assertEquals(d.calls, []);
});

Deno.test('a signed-in caller gets their receipt', async () => {
  const res = await handleReceiptRequest(get(`receipt=${ID}`, { Authorization: 'Bearer good' }), deps());
  assertEquals(res.status, 200);
  assertEquals(res.headers.get('Content-Disposition'), 'inline; filename="receipt-R-000007.pdf"');
});

Deno.test('a database error is also just not found', async () => {
  const res = await handleReceiptRequest(
    get(`token=${TOKEN}`),
    deps({ byToken: () => Promise.reject(new Error('boom')) }),
  );
  assertEquals(res.status, 404);
});

Deno.test('only GET and POST', async () => {
  const res = await handleReceiptRequest(new Request(`https://x.test/?token=${TOKEN}`, { method: 'DELETE' }), deps());
  assertEquals(res.status, 405);
});

Deno.test('a receipt that cannot be drawn is a 500, not a PDF with a box', async () => {
  const res = await handleReceiptRequest(
    get(`token=${TOKEN}`),
    deps({ byToken: () => Promise.resolve([{ ...row('R-1'), building: '🏠' }]) }),
  );
  assertEquals(res.status, 500);
  assert((await res.text()).includes('render_failed'));
});

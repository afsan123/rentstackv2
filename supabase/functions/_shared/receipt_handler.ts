// The request logic of the receipt-pdf function, with the database and the
// font files passed in so it can be tested without either.
import { type Fonts, type ReceiptPdfData, renderReceiptPdf } from './receipt_pdf.ts';

/** A receipt as get_receipt_by_token and get_receipt return it. */
export type ReceiptRow = {
  number: string;
  unit: string;
  building: string;
  amount: number | string;
  paid_on: string;
  channel: ReceiptPdfData['channel'];
  trx_id: string | null;
  remaining: number | string;
  voided?: boolean;
};

export type Deps = {
  /** Receipts of the bill behind a link, newest first; none for a bad token. */
  byToken(token: string): Promise<ReceiptRow[]>;
  /** One receipt for the signed-in caller; none if they may not read it. */
  byId(id: string, jwt: string): Promise<ReceiptRow[]>;
  fonts: Fonts;
};

const TOKEN = /^[0-9a-f]{64}$/;
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function json(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

// Every way of not getting a receipt looks the same, so a probe learns nothing.
const notFound = () => json({ error: 'not_found' }, 404);

export async function handleReceiptRequest(req: Request, deps: Deps): Promise<Response> {
  if (req.method !== 'GET' && req.method !== 'POST') return json({ error: 'method not allowed' }, 405);
  const url = new URL(req.url);
  const lang = url.searchParams.get('lang') === 'en' ? 'en' : 'bn';
  const token = url.searchParams.get('token');
  const id = url.searchParams.get('receipt');
  const number = url.searchParams.get('number');

  let rows: ReceiptRow[] = [];
  try {
    if (token !== null) {
      if (!TOKEN.test(token)) return notFound();
      rows = await deps.byToken(token);
    } else if (id !== null) {
      const auth = req.headers.get('Authorization') ?? '';
      const jwt = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
      if (!UUID.test(id) || !jwt) return notFound();
      rows = await deps.byId(id, jwt);
    } else {
      return notFound();
    }
  } catch {
    return notFound();
  }
  const row = number === null ? rows[0] : rows.find((r) => r.number === number);
  if (!row) return notFound();

  try {
    const pdf = await renderReceiptPdf({
      number: row.number,
      unit: row.unit,
      building: row.building,
      amount: Number(row.amount),
      paidOn: row.paid_on,
      channel: row.channel,
      trxId: row.trx_id,
      remaining: Number(row.remaining),
      lang,
      voided: row.voided === true,
    }, deps.fonts);
    return new Response(pdf as Uint8Array<ArrayBuffer>, {
      status: 200,
      headers: {
        'Content-Type': 'application/pdf',
        'Content-Disposition': `inline; filename="receipt-${row.number}.pdf"`,
        // A receipt can be voided later; never serve a stale copy.
        'Cache-Control': 'no-store',
      },
    });
  } catch (e) {
    console.error('receipt-pdf: render failed', e instanceof Error ? e.message : 'unknown');
    return json({ error: 'render_failed' }, 500);
  }
}

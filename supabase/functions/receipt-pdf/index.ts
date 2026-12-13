// Serves a receipt as a PDF. Two ways in:
//   ?token=<bill link token>   the tenant's link: that bill's newest receipt
//                              (or ?number=R-000002 for a specific one);
//                              anyone holding the link, no sign-in.
//   ?receipt=<id> + a user's   a signed-in owner, manager or tenant who may
//   Authorization header       read that receipt.
// ?lang=bn (default) or en. Reads go through get_receipt_by_token and
// get_receipt, so access rules live in the database, not here.
import { createClient } from '@supabase/supabase-js';
import { handleReceiptRequest, type ReceiptRow } from '../_shared/receipt_handler.ts';

const dir = new URL('../_shared/fonts/', import.meta.url);
const read = (name: string) => Deno.readFile(new URL(name, dir));
const fonts = {
  bengali: await read('NotoSansBengali-Regular.ttf'),
  bengaliBold: await read('NotoSansBengali-Bold.ttf'),
  latin: await read('NotoSans-Regular.ttf'),
};

const url = Deno.env.get('SUPABASE_URL');
const anonKey = Deno.env.get('SUPABASE_ANON_KEY');

Deno.serve((req) => {
  if (!url || !anonKey) {
    return new Response(JSON.stringify({ error: 'not configured' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  return handleReceiptRequest(req, {
    fonts,
    async byToken(token) {
      const db = createClient(url, anonKey, { auth: { persistSession: false } });
      const { data, error } = await db.rpc('get_receipt_by_token', { p_token: token });
      if (error) throw error;
      return (data ?? []) as ReceiptRow[];
    },
    async byId(id, jwt) {
      const db = createClient(url, anonKey, {
        global: { headers: { Authorization: `Bearer ${jwt}` } },
        auth: { persistSession: false },
      });
      const { data, error } = await db.rpc('get_receipt', { p_receipt: id });
      if (error) throw error;
      return (data ?? []) as ReceiptRow[];
    },
  });
});

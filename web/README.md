# RentStack web

The pages a tenant opens from an SMS link: no sign-in, no app install.
Bangla first, with an English toggle.

## Run

```bash
pnpm install && pnpm dev
```

## Routes

| Route | Shows | Demo link |
| --- | --- | --- |
| `/b/[token]` | Bill, how to pay, "I've paid" form | `/b/demo` |
| `/r/[token]` | Receipt for a confirmed payment | `/r/demo-paid` |

Any other token returns a 404 "link expired" page. `/` is a demo index.

## Layout

| Path | Responsibility |
| --- | --- |
| `app/` | Routes and styles |
| `components/` | Bill, receipt and language-toggle views |
| `lib/` | Money formatting, claim validation, strings, demo data |
| `app/styles/` | `tokens.css`, `bundle.css` and fonts, copied from `../RentStack/` |

## Test

```bash
pnpm test && pnpm lint && pnpm build
```

## Data source

With `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` set
(in `.env.local`, which is git-ignored), the pages call the Supabase functions
`get_bill_by_token`, `get_receipt_by_token` and `submit_payment_claim` (the claim
form posts to `/api/claims`). Without them the pages use the demo data in
`lib/demo-data.ts`, so `/b/demo` and `/r/demo-paid` always work. Only the
publishable key belongs here.

The bill page (`/b/[token]`) passes the token to `get_bill_by_token`, which
returns one row (rent, service charge and adjustment lines, total, pay-to
channels, pending-claim flag) or nothing for an unknown, expired or revoked
token, and nothing becomes the 404 page. A discount is a negative adjustment and
reads "Discount ৳ 500". The page stays `force-dynamic` and `cacheComponents`
stays off in `next.config.ts`, so a bill is never served stale.

`get_bill_by_token`, `submit_payment_claim` and `get_receipt_by_token` are in
`supabase/migrations/` (Phases 4 and 5). The bill page shows what is still owed
(`owed`), a claim error is a word from the database shown as a sentence in both
languages (`claimError` in `lib/strings.ts`), and the receipt page links to the
PDF served by the `receipt-pdf` function.

## Demo limits

- Demo tokens are fixed strings. Real links will be signed, expiring and
  revocable.
- With no Supabase configuration, submitting the form shows "Waiting for owner"
  but saves nothing.

## Privacy

Every response sends `Referrer-Policy: no-referrer` and
`X-Robots-Tag: noindex, nofollow`. Keep both: bill links are private.

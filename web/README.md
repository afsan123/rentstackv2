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

## Demo limits

- Tokens are fixed strings. Real links will be signed, expiring and revocable.
- Submitting the form shows "Waiting for owner" but saves nothing, and the app
  never sees it.

## Privacy

Every response sends `Referrer-Policy: no-referrer` and
`X-Robots-Tag: noindex, nofollow`. Keep both: bill links are private.

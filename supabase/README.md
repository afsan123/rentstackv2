# Database

Supabase Postgres, as plain SQL migrations plus a pgTAP suite. Money is `bigint`
poisha. Who may see what is decided here, by row-level security, not in the app.

## Run it

You need a container runtime that speaks the Docker API. With rootless Podman
(no sudo needed):

```bash
systemctl --user enable --now podman.socket
export DOCKER_HOST=unix:///run/user/$(id -u)/podman/podman.sock
pnpm install
pnpm db:start     # first run downloads the images
pnpm db:reset     # replays every migration from empty
pnpm db:test      # the pgTAP suite
pnpm db:lint
pnpm db:advisors  # Supabase security and performance advisors; must report nothing
```

With Docker, skip the first two lines (and add yourself to the `docker` group).

`pnpm db:start` runs only the database, which is all the tests need. To sign in
from the app, or run the live test, start the API too (gateway, sign-in, REST
and a mail inbox):

```bash
pnpm db:stop && pnpm db:start:api
```

Locally the sign-in codes are free: the numbers below always take code
`123456`, and email codes land in the inbox at
<http://127.0.0.1:54324>. This is set in `config.jsonc` (`auth.sms.test_otp`, and
`templates/code.html` puts the six digits in the email). Real SMS needs a
provider, which is set on the hosted project, never in this file.

To try every role on a phone, reset the database and run `pnpm db:dev-users`.
It sets up one organization with a building and creates these people through the
app's own flows (sign-in, invites). Run it once per reset; it refuses otherwise.

| Role | Number | Sees |
|---|---|---|
| Owner | 01729530153 | everything |
| Manager | 01334567890 | everything except owner-only settings |
| Caretaker | 01334567891 | the one building, no rent or phone numbers |
| Tenant | 01645879128 | their own unit (1A) and this month's bill (sent as a link in the SMS outbox) |

`01970279556` also takes the code, and is used by the live test. These numbers
work only on the local stack.

### Hosted project (the person who owns it does this)

None of our migrations have been applied to the hosted project. Before an app
build can sign in against it: link and push the migrations
(`supabase link`, `supabase db push`), enable the Email provider, and replace the
"Magic Link" email template with the one in `templates/code.html` so the email
carries a code, not only a link. Phone sign-in additionally needs an SMS
provider that delivers in Bangladesh.

## What is where

| Path | |
|---|---|
| `templates/code.html` | The sign-in email: a six digit code, not only a link |
| `migrations/` | One file per change, applied in order. Never edit an applied migration; add a new one |
| `tests/database/00000-test-helpers.sql` | Test helpers (`tests.seed_two_orgs()`, `tests.authenticate_as()`, `tests.as_try()`) |
| `tests/database/10_helpers`, `12_identity`, `14_bootstrap`, `16_invites`, `18_create_property`, `20_integrity`, `22_ledger`, `24_billing`, `26_billing_run`, `28_bill_by_token`, `29_sms_delivery`, `30_audit`, `32_claims`, `33_claim_decisions`, `34_receipts`, `35_payment_reversal` | Behaviour of each part |
| `tests/database/90_matrix.test.sql` | Every persona against every table and operation, plus cross-organization attacks |

## Billing and SMS (Phase 4)

A bill is the ledger charge for one tenancy and month, plus what the ledger does
not hold: due date, sent time and links. Amounts are always read from the ledger
(`bill_summaries`), never stored on the bill.

- `run_billing(org, period)` (owner, manager): posts the charges through `post_charges`, makes a bill and a link per tenancy, and queues an SMS in `sms_outbox` for each tenancy that has a phone. Rent-free tenancies are skipped. Calling it again for the same month is idempotent (no second charge or bill). `resend_bill(bill)` and `revoke_bill_link(bill)` cut off the old links and close the bill's unsent messages (text dropped, `last_error` set to `superseded` or `revoked`); resend then queues a new message.
- Bill links: the token is 64 hex characters; only its sha256 is stored (`bill_links`). The plain link exists only in `sms_outbox.body`, which only the service role can read, and is cleared once the message is sent or its row is closed (resent, revoked, or failed five times). Base URL: only the database setting `app.bill_base_url`, else `https://rentstack.example/b`; no caller can choose it, so nobody can text their own URL under RentStack's sender.
- `get_bill_by_token(token)`: what the web bill page reads (unexpired, not revoked), including the payment channels.
- `payment_channels`: `save_payment_channel(org, channel, account)`, owner only (bkash, nagad, rocket, bank, ...).
- Delivery: the Edge Function `functions/deliver-sms` claims up to 50 queued messages (`claim_sms_batch`, service role only, 5-minute lease), sends them through the provider and records the result (`finish_sms`). It is at least once: a crash after sending can send the same SMS again. A failed send keeps its 5-minute lease, which is the wait before the next try; the fifth failure closes the row. Callers: the service key or a signed-in owner or manager. `SMS_PROVIDER` must be set explicitly; there is no default.

Known gaps (Phase 4):

- No scheduled retry exists: `deliver-sms` runs only when something calls it (the app after a billing run). The hosted project needs a schedule.
- One `deliver-sms` call drains at most 50 messages, from every organization's queue.
- `bill_links.opened_at` can be set by an SMS link-preview fetcher, not only by the tenant.
- `bill_summaries` allocates payments oldest bill first and ignores charges that have no bill row.

## Claims and receipts (Phase 5)

A tenant says "I paid"; the owner confirms; only then does money reach the books
and a receipt exist.

- `get_bill_by_token` now returns `owed` (what is still unpaid on that bill, from `bill_summaries`; negative reads as an advance) and a real `has_pending_claim`.
- `payment_claims`: written only by functions. `submit_payment_claim(token, channel, amount, trx_id, paid_to)` is the bill link's door (anon); `submit_my_claim(bill, ...)` is the signed-in tenant's. Both share `private.create_tenant_claim`. Refusals are words in the error message: `duplicate_trx`, `claim_pending`, `nothing_owed`, `amount_exceeds_owed`, `invalid_claim`, `not_found`. One pending claim per bill; a claim cannot exceed what is owed.
- The TrxID rule is a partial unique index on `(org_id, channel, trx_norm)` for claims that are not rejected; `trx_norm` is the TrxID with spaces removed and upper-cased. A rejected claim frees its TrxID.
- `confirm_claim(claim)` (owner, manager): `post_payment` with ref `claim:<id>` and the receipt, in one transaction; confirming twice returns the same receipt. `reject_claim(claim, reason)` needs a reason. `record_cash(bill, amount, collected_by, idem)`: an owner or manager's entry is confirmed at once; a caretaker's (within their buildings) waits for the owner; the same `idem` key returns the same claim.
- `receipts`: numbered `R-000001` per organization without gaps (`receipt_counters`, locked by the update). A tenant reads only receipts of their own tenancy. `get_receipt_by_token(token)` takes the bill's link token and returns that bill's receipts (never a void one); `get_receipt(id)` serves a signed-in owner, manager or tenant.
- `post_payment_reversal(tenancy, payment_entry, reason)` (owner only): a new `payment_reversal` entry mirrors the payment, once per payment; the receipt is kept and marked void. "Undo for 10 seconds" in the app is a delayed commit and never reaches this.
- PDF: the Edge Function `functions/receipt-pdf` (`?token=` for the link, `?receipt=` with a user's token; `?lang=bn|en`). Text is shaped with HarfBuzz (`harfbuzzjs`) and every glyph is drawn as an outline, because PDF libraries that embed the font write plain advances and get Bangla conjuncts, vowel signs and the nukta wrong. Fonts (Noto, OFL) are in `functions/_shared/fonts/` and listed in `config.jsonc` as `static_files`. Not selectable text. `deno test` includes shaping checks against HarfBuzz's own output for ক্ষ, কি, শ্রী, পেয়েছেন.

Known gaps (Phase 5):

- The app has no screen for reversing a payment; `PaymentRepository` has no method for it yet.
- There is no payment-channel screen: the app's claim sheet still lists the demo channel kinds, and a tenant cannot read `payment_channels` (the web bill page gets them from `get_bill_by_token`).
- Nothing in the app tells the owner a bill SMS failed beyond a note.
- A bill link expires after 90 days, and the receipt link is the same link, so an old receipt is then reached by signing in.
- `receipt-pdf` has not been run under `supabase functions serve` (the handler and PDF code are tested under `deno test`).

Run it locally (the app calls this function after `run_billing`):

```bash
pnpm db:reset && pnpm db:start:api
SMS_PROVIDER=log pnpm exec supabase functions serve deliver-sms
```

`log` prints the message in the function's output and sends nothing. For a quick
check without the edge runtime, `deno run -A --config supabase/functions/deno.json
supabase/functions/deliver-sms/index.ts` with `SUPABASE_URL`,
`SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_ANON_KEY` and `SMS_PROVIDER=log` set
serves it on port 8000. `pnpm functions:test` type-checks it and runs its Deno tests.

`pnpm db:dev-users` bills the tenant's month and, with `SUPABASE_SERVICE_ROLE_KEY`
(local key from `pnpm exec supabase status`) in the environment, prints the bill
link; without it, it prints a `psql` line that reads the link from the outbox.
The link uses the default host `rentstack.example/b`, which does not open the local web app unless that host is swapped for the local web URL (`/b/<token>`) or `app.bill_base_url` is set.
The link can be read only until `deliver-sms` sends the message, which clears it.

Hosted project, still to do by the person who owns it: apply the migrations,
set `SMS_PROVIDER` as a function secret (and add a real provider adapter in
`functions/_shared/sms.ts` once one that delivers in Bangladesh is chosen), set
`app.bill_base_url` to the real web address (ending in `/b`), deploy the
function (`supabase functions deploy deliver-sms`), and call it on a schedule.

## The ledger

`journal_entries` and `journal_lines` hold double-entry books for each tenancy
(debit positive, credit negative, bigint poisha). Nothing writes to them
directly; `post_charges(tenancy, month)`, `post_adjustment(tenancy, month,
reason, amount)` and `post_payment(tenancy, amount, ref)` do, for owners and
managers only. Postings are safe to repeat (a month is charged once; a payment
`ref` posts once). Every entry sums to zero, checked at commit. Rows cannot be
updated or deleted, and a tenancy with entries cannot be deleted. Corrections are
new entries. `tenancy_balances` shows what each tenancy owes and holds in
advance. Tenants read their own tenancy's entries; caretakers read none.

## Rules

- Authorization comes from tables (memberships, capability presets, property scopes), never from JWT claims. Remove a membership and access ends on the next request.
- Helpers that policies call live in the `private` schema, are `STABLE SECURITY DEFINER` with `set search_path = ''`, and check `auth.uid()` themselves.
- Every child row carries `org_id` and a composite foreign key to its parent.
- `anon` holds no privilege on any table.
- **A new table is not done until it has a row in `kind_expects` in `90_matrix.test.sql`.** The last tests in that file fail if a table is missing, if row-level security is off, or if `anon` holds any privilege.
- Test personas: `owner_a`, `manager_a`, `staff_a1` (scoped to A1), `staff_a2` (scoped to A2), `tenant_a`, `owner_b`, `staff_b`, `nobody`, `anon`.

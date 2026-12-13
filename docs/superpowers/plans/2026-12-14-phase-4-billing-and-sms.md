# Phase 4: billing and SMS Implementation Plan

**Status:** built (14 December 2026). The exit gate needs an SMS provider and the hosted project; see the roadmap.

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An owner sends a month's bills from the app; each tenant gets an SMS with a link and opens a real bill page backed by the ledger.

**Architecture:** A bill is the ledger charge for one tenancy and month, plus a row that carries what the ledger does not: due date, when it was sent, and links. `run_billing` (SQL, owner/manager) posts charges through `post_charges`, creates bills and bill links, and queues SMS in an outbox. A Supabase Edge Function drains the outbox through an SMS adapter (log-only first). The web page reads a bill through `get_bill_by_token`, which accepts only a token whose hash is stored, unexpired and not revoked.

**Tech Stack:** Postgres + pgTAP, Supabase Edge Function (Deno, TypeScript), Flutter/Riverpod, Next.js.

**Spec:** `RentStack — Architecture, User Flow, Design System & UX Recommendations.md` (billing, bill link, SMS sections); roadmap row "4. Billing and SMS" and fix #4 in `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md`; ledger rules in `docs/superpowers/plans/2026-12-13-phase-3-ledger.md`.

## Global Constraints

- Money is `bigint` poisha in SQL, `int` in Dart and TS. Never `double`.
- Money in the books moves only through `post_charges`, `post_adjustment`, `post_payment`. Never insert journal rows directly. A bill is never edited; a correction is `post_adjustment`.
- Bill-link tokens: only a hash is stored, with expiry and revocation (roadmap fix #4).
- `anon` holds no privilege on any table. Anything `anon` may do is a function.
- A new table is not done until it has a row in `supabase/tests/database/90_matrix.test.sql`.
- Never edit an applied migration; add `supabase/migrations/20261214000100_billing.sql`.
- Security-invoker functions must not `insert ... returning` a row whose select policy looks the row up by id: make the id first.
- Anything that talks to Supabase sits behind a repository interface; tests and demo never touch Supabase.
- Every user-facing string in `app_en.arb` and `app_bn.arb` (web: `lib/strings.ts`); Bangla default, use আপনি.
- The date comes from `clockProvider` in the app. The database uses `current_date`; the app passes the period.
- Only the publishable key goes in the app or web. The Edge Function holds the secret key in Supabase secrets, never in the repo.
- RentStack never holds or routes rent. No receipt before the owner confirms (Phase 5).

## Review Focus

1. A token that is expired, revoked, truncated, empty, or for another bill returns the same "not found" as an unknown token. No error text differs.
2. Running billing twice for a month (double tap, two devices) creates one bill, one link and one SMS per tenancy.
3. A tenant with no phone is billed and named in the result; no SMS is queued. A tenancy that ended before the month is not billed.
4. The outbox keeps the link text only until delivery; afterwards the text is cleared. A failed send is retried, not lost and not sent twice.
5. A rent change after billing, or an adjustment after sending, never alters the charge already posted; the adjustment shows on the bill page.

---

## File structure

| Path | Responsibility |
|---|---|
| `supabase/migrations/20261214000100_billing.sql` | `bills`, `bill_links`, `sms_outbox`, `payment_channels`, view `bill_summaries`, functions below |
| `supabase/tests/database/24_billing.test.sql` | Behaviour of the above |
| `supabase/tests/database/90_matrix.test.sql` | Rows for the four new tables |
| `supabase/functions/_shared/sms.ts` | `SmsProvider` interface, `LogSmsProvider`, `deliverBatch` |
| `supabase/functions/deliver-sms/index.ts` | HTTP entry: claims outbox rows, calls the adapter, records the result |
| `supabase/functions/_shared/sms_test.ts` | Deno tests for `deliverBatch` |
| `app/lib/data/supabase/supabase_billing_repository.dart` | `BillingRepository` over Supabase |
| `web/lib/data.ts`, `web/lib/data.test.ts` | Row mapping for the real bill |

## Decisions

- **Items on a bill** come from the ledger: lines of the month's `charge` entry (rent, service) plus every `adjustment` entry for that tenancy and period. Total is their sum.
- **Paid per bill** is a first-in-first-out allocation: the tenancy's credits to receivable (payments and applied advance) cover the oldest bills first. Computed in `bill_summaries`, not stored.
- **Tokens:** 32 random bytes, base64url, made inside `run_billing`/`resend_bill`. Only `sha256` is stored in `bill_links.token_hash`. Lifetime 90 days from creation. One live link per bill: a new link revokes the old one.
- **Plain link text** exists only in `sms_outbox.body` until delivered; delivery sets `body = null`, `sent_at`. This is the one place a token is readable, and only to the service role.
- **Delivery** is an Edge Function called by the app right after `run_billing` and by a scheduled retry. The adapter interface has one method; a real Bangladesh provider is added when the user chooses one (open item), not guessed now.
- **Payment channels** (owner's bKash, Nagad, Rocket, bank accounts) get a table now because the bill page lists them. No app screen yet; set through `save_payment_channel` and seeded by `dev-users`.
- `has_pending_claim` is `false` until Phase 5 adds claims.
- `cacheComponents` stays off: bill pages are per-token and dynamic.

---

### Task 1: Bills, links, outbox and channels (schema)

**Files:**
- Create: `supabase/migrations/20261214000100_billing.sql`, `supabase/tests/database/24_billing.test.sql`
- Modify: `supabase/tests/database/90_matrix.test.sql`

**Interfaces:**
- Produces tables `bills(id, org_id, tenancy_id, period date, due_date date, charge_entry_id uuid, sent_at timestamptz, created_at)` unique `(tenancy_id, period)`; `bill_links(id, org_id, bill_id, token_hash bytea unique, expires_at, revoked_at, opened_at)`; `sms_outbox(id, org_id, bill_id, to_phone, body text null, attempts int, sent_at, last_error, created_at)`; `payment_channels(id, org_id, channel text in ('bkash','nagad','rocket','bank'), account text, created_at)` unique `(org_id, channel)`.
- Produces view `bill_summaries` (security_invoker): `bill_id, org_id, tenancy_id, period, due_date, sent_at, total, paid, owed`.
- Produces `save_payment_channel(p_org uuid, p_channel text, p_account text) returns uuid`, owner only.

- [ ] **Step 1: Write failing tests** in `24_billing.test.sql`: `owner_a` and `manager_a` read bills of org A; `staff_a1` reads none; `tenant_a` reads only the bill of their tenancy; `owner_b` reads none of A's; nobody can insert or update `bills`, `bill_links`, `sms_outbox` directly (privilege denied); `staff_a1` reads no `sms_outbox` or `bill_links`; `owner_a` can `save_payment_channel`, `manager_a` cannot; saving the same channel twice updates the account.
- [ ] **Step 2: Run `pnpm db:reset && pnpm db:test`** — expect the new file to fail (relations missing).
- [ ] **Step 3: Write the migration.** Composite foreign keys `(tenancy_id, org_id)` as in `journal_entries`; RLS on all four tables; no insert/update/delete grants to `authenticated`; select policies use the existing `private.has_org_capability` helpers (`finance.read`) and `private.is_tenant_of_tenancy` for `bills` and `bill_summaries`. `bill_links` and `sms_outbox` are readable by nobody except through functions. `bill_summaries` implements the FIFO allocation in the Decisions section.
- [ ] **Step 4: Add the four tables to `kind_expects` in `90_matrix.test.sql`.**
- [ ] **Step 5: Run `pnpm db:reset && pnpm db:test && pnpm db:lint && pnpm db:advisors`** — expect all pass, advisors report nothing.
- [ ] **Step 6: Commit** `feat(db): bills, bill links, sms outbox, payment channels`.

---

### Task 2: The billing run

**Files:**
- Modify: `supabase/migrations/20261214000100_billing.sql` (same unapplied file only until committed; after that add `20261214000200_*`)
- Test: `supabase/tests/database/24_billing.test.sql`

**Interfaces:**
- Consumes: `post_charges`, `post_adjustment`, `private.begin_posting`.
- Produces `run_billing(p_org uuid, p_period date) returns table (tenancy_id uuid, bill_id uuid, queued boolean)`: for every tenancy of the org active during the month and with no bill yet, posts the charge, creates the bill (`due_date = period + due_day - 1 days + 1 month`, matching the demo: month after period at the tenancy's `due_day`), creates a link, and queues an SMS when the tenancy has a phone (`queued = false` otherwise). Repeating it returns existing rows with `queued = false`.
- Produces `resend_bill(p_bill uuid) returns void` (revokes old link, creates a new one, queues SMS) and `revoke_bill_link(p_bill uuid) returns void`.
- Produces `private.new_bill_link(p_org uuid, p_bill uuid) returns text` (the plain token), not callable by `authenticated`.

- [ ] **Step 1: Write failing tests**: two tenancies (one without a phone) billed once → two bills, one outbox row; second call → no new rows; tenancy with `ended_on` before the month is skipped; future month beyond next month raises `22023`; `staff_a1`, `tenant_a`, `owner_b` raise `42501`; changing rent after the run leaves the charge amount unchanged; `resend_bill` leaves exactly one unrevoked, unexpired link; every posted entry still sums to zero.
- [ ] **Step 2: Run `pnpm db:test`** — expect fail (function missing).
- [ ] **Step 3: Implement the three functions** (security definer, `search_path = ''`, authorization first via `private.begin_posting` per tenancy). Token via `extensions.gen_random_bytes(32)`, hashed with `extensions.digest(..., 'sha256')`. The outbox body is the Bangla message with the link `<base>/b/<token>`; the base URL is read from a one-row `app_settings` value or a function argument — decide in this step and record it in the Decisions section.
- [ ] **Step 4: Run `pnpm db:test && pnpm db:lint && pnpm db:advisors`** — expect pass.
- [ ] **Step 5: Commit** `feat(db): run_billing, resend_bill, revoke_bill_link`.

---

### Task 3: Reading a bill from a link

**Files:**
- Modify: `supabase/migrations/20261214000100_billing.sql`
- Test: `supabase/tests/database/24_billing.test.sql`

**Interfaces:**
- Produces `get_bill_by_token(p_token text) returns table (token text, unit text, building text, period date, due_date date, items jsonb, total bigint, channels jsonb, has_pending_claim boolean)`, executable by `anon` and `authenticated`. Returns no rows for any unusable token. Sets `bill_links.opened_at` the first time. `items` is `[{"kind":"rent"|"serviceCharge"|"adjustment","amount":n,"note":text|null}]`; `channels` is `[{"channel":..,"account":..}]`.

- [ ] **Step 1: Write failing tests** as `anon`: valid token returns the bill with correct total (rent + service + a posted adjustment); `opened_at` set once; expired (`expires_at` in the past), revoked, unknown, empty string, 1-character and 500-character tokens all return zero rows without raising; after `resend_bill` the old token returns zero rows and the new one works; the function returns nothing about other bills or tenants; `anon` still has no table privilege.
- [ ] **Step 2: Run `pnpm db:test`** — expect fail.
- [ ] **Step 3: Implement** with `security definer`, `search_path = ''`, hash the input, single lookup by `token_hash`, a constant-shape empty result for every failure.
- [ ] **Step 4: Run `pnpm db:test && pnpm db:lint && pnpm db:advisors`** — expect pass.
- [ ] **Step 5: Commit** `feat(db): get_bill_by_token`.

---

### Task 4: SMS delivery

**Files:**
- Create: `supabase/functions/_shared/sms.ts`, `supabase/functions/_shared/sms_test.ts`, `supabase/functions/deliver-sms/index.ts`
- Modify: `supabase/migrations/20261214000100_billing.sql` (service-role functions `private`-free: `claim_sms_batch(p_limit int)`, `finish_sms(p_id uuid, p_error text)`), `package.json` (`functions:test` script)

**Interfaces:**
- Produces `interface SmsProvider { send(to: string, text: string): Promise<void> }`; `class LogSmsProvider implements SmsProvider` (writes `to` and text to the console); `deliverBatch(rows: {id: string; to: string; body: string}[], provider: SmsProvider): Promise<{id: string; error: string | null}[]>`.
- Database: `claim_sms_batch` locks unsent rows with `for update skip locked`, bumps `attempts`, returns them; `finish_sms` sets `sent_at` and clears `body` on success, or stores `last_error` on failure. Both executable by `service_role` only.

- [ ] **Step 1: Install Deno if missing** (`npm i -D deno` or the release from github.com); add `functions:test` running `deno test supabase/functions`.
- [ ] **Step 2: Write failing tests** in `sms_test.ts`: a provider that throws on one row yields an error for that row and success for the others; rows are not sent twice in one call; `LogSmsProvider` does not throw. Add pgTAP tests: `authenticated` and `anon` cannot execute the two functions; `finish_sms` success clears `body`; two concurrent claims never return the same row.
- [ ] **Step 3: Run both suites** — expect fail.
- [ ] **Step 4: Implement `deliverBatch`, the SQL functions and `deliver-sms/index.ts`** (requires the caller to be a signed-in owner or manager of the org, or a scheduled call carrying the service key; it uses the service key from Supabase secrets).
- [ ] **Step 5: Run `pnpm db:test && pnpm functions:test`; start the stack and call the function** once against a billed month, confirm the log shows the message and the outbox row has `body is null`.
- [ ] **Step 6: Commit** `feat: sms outbox delivery with a log-only provider`.

---

### Task 5: The app's billing repository

**Files:**
- Create: `app/lib/data/supabase/supabase_billing_repository.dart`, `app/test/supabase_billing_repository_test.dart`
- Modify: `app/lib/data/providers.dart` (live mode uses it, replacing `EmptyBillingRepository`), `app/integration_test/` live test, `app/lib/l10n/app_en.arb`, `app_bn.arb` if a new error string is needed

**Interfaces:**
- Consumes: `BillingRepository` (`watchBills`, `preview`, `send`, `addAdjustment`), `run_billing`, `bill_summaries`, `post_adjustment`, the `deliver-sms` function.
- Produces `SupabaseBillingRepository(SupabaseClient client, String orgId)`.
- `preview(period)` computes from tenancies without a bill (no write). `send(period)` calls `run_billing`, then invokes `deliver-sms`; returns `BillingResult(sent, missingPhone)` where `sent` counts rows queued and delivered and `missingPhone` lists the tenancies with `queued = false` and no phone. `addAdjustment` calls `post_adjustment` for the bill's tenancy and period.

- [ ] **Step 1: Write failing tests** with a fake client: `send` maps `queued=false` rows without a phone into `missingPhone`; `bill_summaries` rows map to `Bill` with `items`, `paid`, `sentAt`; a repeat `send` reports `sent == 0`. Do not use `await stream.first`.
- [ ] **Step 2: Run `cd app && flutter test`** — expect fail.
- [ ] **Step 3: Implement the repository** following the pattern of `supabase_property_repository.dart` (`_watch`), and wire it in `providers.dart` for live mode only.
- [ ] **Step 4: Extend the live test** (against the local stack): sign in as owner, send the current month, read it back, then adjust.
- [ ] **Step 5: Run `cd app && flutter analyze && flutter test`**, then the live test; add no new route (layout sweep unchanged).
- [ ] **Step 6: Commit** `feat(app): billing over Supabase`.

---

### Task 6: The live bill page

**Files:**
- Modify: `web/lib/data.ts`, `web/lib/strings.ts` (any new text), `web/README.md`
- Test: `web/lib/data.test.ts`

**Interfaces:**
- Consumes: `get_bill_by_token` row shape from Task 3. `BillData.items` gains `'adjustment'` kind with an optional `note`; `getBill` maps it.

- [ ] **Step 1: Write failing tests** for `getBill` with a mocked client: adjustment items map; a null or empty result returns `null`; an error returns `null`; an expired token (no rows) renders the existing not-found page.
- [ ] **Step 2: Run `cd web && pnpm test`** — expect fail.
- [ ] **Step 3: Update `getBill` and the bill page** to show adjustments with their note and both languages in `lib/strings.ts`.
- [ ] **Step 4: Run `cd web && pnpm test && pnpm lint && pnpm build`.**
- [ ] **Step 5: Commit** `feat(web): real bill from get_bill_by_token`.

---

### Task 7: Dev data, docs and the end-to-end check

**Files:**
- Modify: `supabase/dev-users.mjs` (create a payment channel, bill the month through `run_billing`, print the tenant's bill link from the outbox using the service key locally), `supabase/README.md`, `app/README.md`, `web/README.md`, `CLAUDE.md` (add: money in bills is read from the ledger; bill-link tokens are hashed), `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md` (roadmap status), this plan (status and "what was built")

- [ ] **Step 1: Update `dev-users.mjs`**: replace the direct `post_charges` call with `run_billing`; keep it refusing to rerun.
- [ ] **Step 2: Full check**: `pnpm db:reset && pnpm db:dev-users`, open the printed link in the local web app (`web` pointed at the local stack) and confirm the bill; sign in as the tenant in the app and see the same total.
- [ ] **Step 3: Run the whole verify block from `CLAUDE.md`** plus `pnpm functions:test`; expect all green.
- [ ] **Step 4: Commit docs** `docs: phase 4 billing`.

---

## Not in this phase

- A real SMS provider (needs the user's choice and a provider that delivers in Bangladesh); the second provider in the roadmap row waits for it.
- Claims, receipts and the Phase 5 `get_receipt_by_token`, `submit_payment_claim`.
- An owner screen to manage payment channels; a tenant-invite screen.
- Hosted project setup (the user's job, see `supabase/README.md`).

## Self-review

- Spec coverage: billing run (T2), SMS adapter (T4), hashed/expiring/revocable tokens (T1–T3), web page (T6), `BillingRepository` (T5), roadmap exit gate "a real tenant opens a bill from an SMS" is only partly exercised locally in T7 (see "Not verified" below) and for real once a provider and the hosted project exist.
- Review Focus 1 → T3; 2, 3 → T2 (and T5 for the app result); 4 → T4; 5 → T2 and T3.
- Names used across tasks: `run_billing`, `resend_bill`, `revoke_bill_link`, `get_bill_by_token`, `bill_summaries`, `claim_sms_batch`, `finish_sms`, `deliverBatch`, `SmsProvider`.
- Open items the implementer must settle and write into Decisions: where the bill link base URL lives (T2 Step 3).

## What was built / decisions that differ from the plan

- Migrations: `20261214000100` (bills, bill links, outbox, payment channels, `bill_summaries`), then separate files `000200` (`run_billing`, `resend_bill`, `revoke_bill_link`), `000300` (skip rent-free tenancies), `000400` (`get_bill_by_token`), `000500` (outbox delivery), `000600` (claim lease), instead of editing one file; an applied migration is never edited.
- Token: 64 hex characters; only the sha256 of the hex text is stored. Link is `<base>/<token>`; the default base ends in `/b` (`https://rentstack.example/b`). `run_billing(p_org, p_period)` takes the base only from the database setting `app.bill_base_url` (a caller-chosen base was removed in `000900`: any owner could have texted arbitrary URLs).
- Tenancies with zero rent and charges are skipped (no bill, no SMS) instead of aborting the run.
- `claim_sms_batch` and `finish_sms` are `service_role` only. A claimed row is held by a 5-minute lease, so a second worker does not double-send; delivery is at least once.
- The SMS provider has no default: `SMS_PROVIDER` must be set (`log` for local). An unset or unknown value returns 500 before anything is claimed.
- `BillingResult` gained `deliveryFailed`; the billing run screen shows a note for it (both languages). `sent` is read back from this organization's bills of the month.
- Final review fixes: `000700` (`bill_summaries` counted held advances twice), `000800` (a failed send keeps its lease; the fifth failure drops the text), `000900` (no `p_base_url`; resend and revoke close unsent messages), `001000` (a discount cannot take a month below zero).
- Payment channel `rocket` is allowed in `payment_channels`, and the web bill page and claim form offer it.
- `dev-users.mjs` now bills through `run_billing`, saves a bKash channel, and prints the tenant's link when `SUPABASE_SERVICE_ROLE_KEY` is set.

Not verified (run locally in T7 was DB, REST, web build and the log provider only):

- The printed link was not opened in the web app, and the tenant did not sign in to the app to see the same total.
- `flutter test integration_test -d linux` and the app's live test were not run.
- `supabase functions serve deliver-sms` was not run (the function was run with `deno run`); the live path through the gateway is untested.
- No real SMS provider or hosted project was involved.

Known gaps:

- No screen to set payment channels (`save_payment_channel` exists, owner only).
- No tenant-invite UI.
- The delivery batch is global across organizations, and drains at most 50 per call.
- No scheduled retry exists: `deliver-sms` runs only when called; the hosted project needs a schedule.
- `opened_at` can be set by SMS link-preview fetchers.
- The web bill's "You owe" ignores paid and advance because `get_bill_by_token` returns no owed amount. Must be settled before Phase 5 payments.
- FIFO allocation in `bill_summaries` ignores charges that have no bill row.

# RentStack: Remaining Work Implementation Plan (Hosted setup, Phases 5–8, known gaps)

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:subagent-driven-development or superpowers:executing-plans. This file is the master sequence; split it into one file per phase (same format as the Phase 4 plan) when each phase starts.

## Context

Phases 0–4 are merged to `main` (PR #3 ledger, PR #4 billing + SMS). Left: the hosted Supabase project and a real SMS provider (unblocks the Phase 4 gate and real sign-in), Phases 5–8, and a list of known gaps. In live mode payments and issues are still `EmptyPaymentRepository` / `EmptyIssueRepository` (`app/lib/data/supabase/empty_repositories.dart`). Web `/api/claims` and `/r/[token]` call `submit_payment_claim` / `get_receipt_by_token`, which exist in no migration.

**Goal:** One building completes a full rent month on real data: bill SMS → tenant pays by bKash/Nagad/Rocket/bank/cash → owner confirms → Bangla PDF receipt → owner report ties to the ledger, with caretakers able to work offline.

**Architecture:** Same pattern as Phases 1–4: SQL functions + RLS + pgTAP first; repository interface with demo/empty impl; Supabase impl behind `appModeProvider`; money only via `post_*` functions; every table gets a row in `90_matrix.test.sql`.

**Tech Stack:** Postgres/pgTAP, Supabase Edge Functions (Deno), Flutter/Riverpod/go_router (+ drift for Phase 7), Next.js tenant pages.

## Global Constraints (from CLAUDE.md, apply to every task)

- Money `int` poisha (SQL `bigint`), never `double`; lakh grouping; negative balance reads "Advance ৳ 5,000".
- Strings in both `app_en.arb` / `app_bn.arb` (web: `lib/strings.ts`), then `flutter gen-l10n`; Bangla default, আপনি.
- Tokens only; no hex in features; `RsGroup` rows; one primary `RsButton`; ≤4 tabs; screens use `RsPage`/`RsColumn`.
- Never edit an applied migration; new table ⇒ `90_matrix` row; `anon` has no table privilege; no `insert … returning` of an id-looked-up row in security-invoker functions; always pass `ascending` to `order()`; null-safe access checks (`not coalesce(match,false)`).
- Never insert journal rows directly; mistakes are new entries. No receipt before owner confirms. Bill money read from `bill_summaries`.
- `clockProvider` not `DateTime.now()`; never `await stream.first` in UI; new routes in `test/layout_sweep_test.dart`.
- `SMS_PROVIDER` set explicitly; `deliver-sms` is at-least-once. RentStack never holds or routes rent.
- Verify each task with the CLAUDE.md commands (`flutter analyze && flutter test`, `pnpm test && lint && build`, `pnpm db:reset && db:test && db:lint && db:advisors`).

## Review Focus (failure modes no spec line tests directly)

1. Tenant A opens tenant B's receipt/claim by guessing ids or tokens → identical "not found", no leak.
2. Owner double-taps Confirm, or two managers confirm at once → exactly one payment entry and one receipt number.
3. Same TrxID with different case/whitespace, or on another channel, or in another org → rejected only where it is a true duplicate (same org + channel, normalised).
4. Claim amount greater than owed, zero, or for a bill already fully paid → clear rejection; overpayment shows as advance, not an error, when owner records it.
5. Offline cash entry replayed after a retry, partial upload, or app reinstall → posts once (idempotency key = client-generated UUID).

---

## Track A — Hosted project and SMS (your side + one code task). Do first.

| # | Step | Who | Result |
|---|---|---|---|
| A1 | Create hosted Supabase project; `supabase link`; `supabase db push` | You | Migrations through `20261214001000` applied |
| A2 | Enable Email provider with the code template in `supabase/templates/` | You | Email OTP sign-in works |
| A3 | Choose SMS provider that delivers in Bangladesh (shortlist: SSL Wireless, Alpha SMS, Twilio; check BTRC masking/sender-ID registration and OTP route) | You decide, I compare in a short note | Provider + credentials |
| A4 | Set secrets (`SMS_PROVIDER`, provider keys), `app.bill_base_url`; keep secret key out of repo | You | Config in hosted project only |
| A5 | **Code:** real adapter in `supabase/functions/_shared/sms.ts` implementing `SmsProvider`; Deno tests with a stubbed `fetch` (success, 4xx permanent fail, 5xx retry, timeout); BN text uses Unicode SMS segmenting | Me | `deliver-sms` sends via provider; `log` stays default for local |
| A6 | Deploy `deliver-sms`; schedule retries (pg_cron → function call every 5 min); Auth SMS hook for phone OTP via same provider | Me + you | Phone sign-in on device |
| A7 | **Gate:** real tenant opens a bill from an SMS; tenant signs in and sees same total | Both | Phase 4 exit gate closed |

Also close here: run the unverified tooling checks (`flutter test integration_test -d linux`, `supabase functions serve deliver-sms`, open a bill link in web); fix "any owner can drain shared SMS queue" by scoping `claim_sms_batch` to the caller's org for user calls and leaving all-org drain to service role (new migration `…_sms_scope.sql`, test in `29_sms_delivery.test.sql`).

---

## Phase 5 — Claims and receipts (~2 wk)

**Spec rows:** roadmap Phase 5; fixes #2, #3 and the web/receipt notes in the demo plan. Gate: duplicate TrxID rejected; Bangla conjuncts correct in PDF.

### Task 5.0: Owed amount on the bill (pre-req)
- Files: new `supabase/migrations/20261215000100_bill_owed.sql`; `supabase/tests/database/28_bill_by_token.test.sql`; `web/lib/data.ts`, `web/lib/data.test.ts`, `web/app/r/[token]/page.tsx`, `web/lib/strings.ts`.
- Interfaces — Produces: `get_bill_by_token` gains `owed bigint` (the tenancy's `bill_summaries` balance for that bill after FIFO allocation; negative ⇒ advance) and `has_pending_claim` becomes real (exists submitted claim).
- Steps: pgTAP test first (bill 10 000, payment 4 000 ⇒ owed 6 000; advance ⇒ negative); drop+recreate function in new migration; web shows "You owe" from `owed`, "Advance" when negative; web test.

### Task 5.1: Claims schema and `submit_payment_claim`
- Files: `supabase/migrations/20261215000200_claims.sql`, `supabase/tests/database/32_claims.test.sql`, `90_matrix.test.sql`.
- Produces: table `payment_claims(id, org_id, bill_id, tenancy_id, channel, amount, trx_id, trx_norm, paid_to, state submitted|confirmed|rejected, reject_reason, submitted_at, decided_at, decided_by, receipt_id, source tenant|owner_cash, idem_key)`; **unique index `(org_id, channel, trx_norm)` where `trx_norm is not null`** (trim + upper-case); channel check includes `rocket`; `submit_payment_claim(p_token text, p_channel text, p_trx text, p_amount bigint, p_paid_to text) returns uuid` (definer, anon-callable, token-validated exactly like `get_bill_by_token`, one live submitted claim per bill, amount > 0).
- Tests: duplicate TrxID (case/space variants) raises `23505` mapped to a stable message; same TrxID on another channel/org allowed; `rocket` accepted; bad token returns the same not-found; second pending claim on a bill refused.
- Web: `/api/claims` maps DB errors to existing strings; add duplicate-TrxID string (EN/BN).

### Task 5.2: Confirm / reject / owner cash
- Files: `supabase/migrations/20261215000300_claim_decisions.sql`, `…/33_claim_decisions.test.sql`.
- Produces: `confirm_claim(p_claim uuid) returns uuid` (owner/manager only; locks claim row; calls `post_payment(tenancy, amount, 'claim:'||id, current_date)`; creates receipt; idempotent); `reject_claim(p_claim uuid, p_reason text)`; `record_cash(p_bill uuid, p_amount bigint, p_collected_by text, p_idem uuid)` which creates a confirmed claim + payment in one transaction (idempotent on `p_idem`, needed by Phase 7).
- Tests: double confirm ⇒ one journal entry; concurrent confirm; caretaker may `record_cash` only for permitted properties; tenant cannot confirm; confirm of rejected claim refused.

### Task 5.3: Receipts and tenant isolation
- Files: `…20261215000400_receipts.sql`, `34_receipts.test.sql`, matrix row.
- Produces: table `receipts(id, org_id, claim_id unique, number, issued_at, …)`, sequential number per org via counter row (no gaps under concurrency); RLS: owner/manager by org+scope, **tenant only where `private.is_tenant_of_tenancy(tenancy_id)`** (same helper used by ledger); `get_receipt_by_token(p_token text)` anon definer; receipt exists only after confirm.
- Tests: tenant B selecting tenant A's receipt returns 0 rows; unknown/expired token ⇒ no rows.

### Task 5.4: Reversal for a wrong payment
- Files: `…20261215000500_payment_reversal.sql`, `22_ledger.test.sql` additions.
- Produces: `post_payment_reversal(p_tenancy uuid, p_original_entry uuid, p_reason text) returns uuid` (new `reversal` entry kind mirroring the payment lines, `ref = 'rev:'||original`, once per original); owner-only; marks receipt `void` (receipt row kept, shown "Void"). "Undo 10 s" stays delayed-commit in the app.
- Tests: reversal restores balance; second reversal returns same entry; ledger stays balanced and append-only.

### Task 5.5: Bangla PDF receipt
- Files: `supabase/functions/receipt-pdf/index.ts`, `…/receipt_test.ts`; app `receipt_screen.dart` share action.
- Approach: server-rendered PDF in an Edge Function with an embedded Bangla font (Noto Sans Bengali) and a shaper that handles conjuncts (render HTML→PDF via a hosted-compatible lib, or pre-shaped SVG paths); decide engine in a 1-hour spike. Gate test: golden PDF/PNG of "শ্রী, ক্ষ, জ্ঞ, দ্ব, ন্দ" strings compared to a reference, plus manual look.
- Auth: owner/manager/own-tenant by JWT, or receipt token.

### Task 5.6: App `SupabasePaymentRepository` + screens
- Files: `app/lib/data/supabase/supabase_payment_repository.dart`, `app/lib/data/providers.dart` (swap out `EmptyPaymentRepository` in live mode), tests with a fake client; owner confirm row/`claim_review.dart` wired; tenant claim flow (`claim_flow.dart`) in-app; strings both languages; `layout_sweep_test.dart` routes.
- Interface: implements existing `PaymentRepository` (`watchClaims`, `watchReceipts`, `submitClaim`, `confirmClaim`, `rejectClaim`, `recordCash`); map DB duplicate-TrxID to a typed `DuplicateTrxIdException`.
- Add owner notification: failed-SMS banner on owner home (known gap) while here, reading `sms_outbox` failures via a view.

**Phase 5 verification:** all pgTAP green incl. matrix; `deno test`; web build; app tests; manual: tenant submits on web with bKash TrxID → owner confirms in app → receipt PDF opens with correct Bangla.

---

## Phase 6 — Owner reporting (~0.5 wk)

- Files: `supabase/migrations/20261216000100_reports.sql`, `…/36_reports.test.sql`; `app/lib/data/supabase/supabase_report_repository.dart`; `app/lib/features/owner/report_screen.dart`; `ReportRepository` interface in `domain/repositories.dart` with demo impl.
- Produces: `collection_report(p_org uuid, p_period date, p_property uuid default null)` → billed, collected (by channel), outstanding, advance; `unpaid_list(p_org, p_period)` → tenancy, unit, owed, days late; both read from `bill_summaries`/journal only. CSV generated client-side from those rows (UTF-8 with BOM so Excel shows Bangla; amounts in taka with 2 decimals from poisha ints, no doubles).
- Tests (gate): sum of report totals equals sum of ledger lines for the period; adjustments/discounts included; reversed payment excluded; caretaker scope respected.
- Also replace "app reads every ledger entry on each refresh" with these server aggregates / paged queries.

---

## Phase 7 — Staff offline and maintenance (~2 wk)

### Task 7.1: Local DB and outbox
- Files: `app/pubspec.yaml` (drift, sqlite3_flutter_libs), `app/lib/data/local/` (tables: `cached_units`, `cached_bills`, `outbox(id uuid, kind, payload json, created_at, attempts, state)`), tests with in-memory drift.
- Produces: `OutboxStore.enqueue(kind, payload)`, `pending()`, `markDone(id)`; entry carries client-generated `idem` UUID.

### Task 7.2: Sync engine
- Files: `app/lib/data/sync/sync_engine.dart`, test with fake repository + connectivity stub.
- Behaviour: drain in order, exponential backoff, treat `record_cash` idempotent replays as success; conflict (bill voided/unit ended) ⇒ outbox row `needs_review`, surfaced to caretaker, never silently dropped.
- Gate test: simulate airplane mode → enter cash → kill app → reconnect with a first attempt that timed out after server commit → exactly one payment entry.

### Task 7.3: App PIN
- Files: `app/lib/features/auth/pin_*`; store hash with salt in secure storage; re-lock on role change, app background > N min, and when role set changes (closes known gap); lockout after 5 tries.

### Task 7.4: Photos and issues
- Files: `supabase/migrations/20261217000100_issues.sql` (`issues`, `issue_photos`, storage bucket with org-scoped policy, matrix rows), `supabase_issue_repository.dart` replacing `EmptyIssueRepository`, image compression (max ~1280px, JPEG q70) and queued upload through the outbox.
- Tests: tenant sees only own unit's issues; caretaker sees assigned property; storage policy denies cross-org read.

---

## Phase 8 — Pilot hardening (~1–2 wk)

| Task | Deliverable | Gate |
|---|---|---|
| 8.1 Crash reporting | Sentry (or equivalent) in app and web; PII scrubbing (no phones, names, amounts in breadcrumbs); release health | Test crash arrives scrubbed |
| 8.2 Backup/restore drill | Documented PITR/daily backup; restore to a scratch project; script that compares ledger totals pre/post | Drill report committed to `docs/ops/` |
| 8.3 Low-end device pass | Test on a ≤2 GB Android; Bangla at 130% font; profile list screens; fix jank | Checklist signed |
| 8.4 Consent records | `consents` table (+ matrix row), versioned privacy text, recorded at invite acceptance, tenant-readable | pgTAP + UI test |
| 8.5 Breach runbook | `docs/ops/breach-runbook.md`: detect, contain (revoke tokens/keys), notify, log | Table-top rehearsal |
| 8.6 Pilot | One building, one full month, daily check of outbox failures and ledger vs reports | Exit gate |

---

## Known-gap cleanup (slot into phases)

| Gap | When | Fix |
|---|---|---|
| Tenant-invite screen | Before pilot (Phase 8.6 prerequisite) | Owner screen calling existing invite function; tests |
| Payment-channel screen | Phase 5.6 | Screen over `save_payment_channel`, repository + demo impl |
| Proration mid-month, SMS poisha | Phase 6 (before pilot billing) | Prorate in `run_billing` by days; show poisha in SMS body; pgTAP |
| FIFO ignores charges without bill row | Phase 5.0 | Include all receivable debits in allocation, or ensure every charge has a bill |
| Same-transaction adjustment order | Phase 5.4 | Order by `(posted_at, seq)` with new sequence column |
| Building delete / archive | Phase 8 | Decide: add `archived_at` (recommended) |
| Bangla dates ignore digit setting | Phase 6 | Route date formatting through the digit setting in `design/format.dart` |
| `dev-users` UTC month | Phase 5 | Use Asia/Dhaka |
| `Poisha` wrapper type | Defer (undecided; ~12 files) | Revisit after Phase 7 |
| Device checks (back gesture, crossfade, PIN re-lock) | A7 / 7.3 | Manual checklist on a phone |
| Validation gate (interviews, 3 pre-orders, lawyer on "owner is payee") | Parallel, before pilot | Owner activity; track in roadmap |

## Sequencing

1. Track A (hosted + SMS) and Phase 5.0 in parallel (different people/areas).
2. Phase 5.1 → 5.2 → 5.3 → 5.4 (DB, serial migrations) while 5.5 spike runs; 5.6 after 5.3.
3. Phase 6, then Phase 7 (7.1–7.3 can start after 5.2 since `record_cash` is the offline payload), 7.4.
4. Phase 8, ending with the pilot month.
One PR per task group (5.0–5.4, 5.5–5.6, 6, 7, 8); merge each to `main` before stacking the next.

## Open decisions (recommendations)

- SMS provider: pick after BTRC masking/OTP-route check; code is provider-agnostic.
- PDF engine: spike result decides (server-side Edge Function recommended).
- Building archive: `archived_at` soft archive.
- Keep `Poisha` as `int` for now.

## End-to-end verification

`pnpm db:reset && pnpm db:test && pnpm db:lint && pnpm db:advisors`; `deno test` in `supabase/functions`; `cd web && pnpm test && pnpm lint && pnpm build`; `cd app && flutter analyze && flutter test && flutter test integration_test -d linux`; then the pilot-month walkthrough on the hosted project.

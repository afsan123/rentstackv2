# Step 0: web and integration CI, and what is owed on the bill link

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make web, functions and the Linux integration test run in CI, and make the tenant's bill page show what is still owed instead of the month's total.

**Architecture:** One new GitHub workflow for the parts no workflow covers today (the iOS workflow already runs `flutter analyze --fatal-infos` and `flutter test` on Flutter 3.47.7; `db.yml` covers the database). `get_bill_by_token` gains `paid` and `owed` read from `bill_summaries`; the web page shows Due, Paid or Advance from them.

**Tech Stack:** GitHub Actions, pnpm 12, Flutter 3.47.7 (CI pin), Postgres/pgTAP, Next.js.

**Spec:** `docs/superpowers/plans/2026-12-14-phase-4-billing-and-sms.md` (known gaps) and the approved remaining-phases plan (Step 0).

## Global Constraints

- Never edit an applied migration; add `supabase/migrations/20261215000100_bill_token_owed.sql`.
- Money is bigint poisha in SQL, integer in TS. A negative balance reads "Advance ৳ 5,000" (no minus sign).
- Every web string in both languages in `web/lib/strings.ts`; Bangla default, use আপনি.
- Only the publishable key in the web pages.
- `get_bill_by_token` keeps returning no rows for any unusable token, with the same shape, and stays executable by `anon` and `authenticated`.
- No hex colours in features.

## Review Focus

1. A fully paid bill reads "Paid", not "Due ৳ 0".
2. A bill the tenant paid ahead (owed negative) reads as an Advance with the absolute amount.
3. A partly paid bill shows the remaining amount, and the month's total is still visible.
4. An unusable token still returns no rows, and `has_pending_claim` stays false.
5. The CI workflow does not run the integration test without a display, and does not run for changes that touch none of its paths.

---

### Task 1: `get_bill_by_token` returns paid and owed

**Files:**
- Create: `supabase/migrations/20261215000100_bill_token_owed.sql`
- Modify: `supabase/tests/database/28_bill_by_token.test.sql`

**Interfaces:**
- Consumes: view `bill_summaries(bill_id, total, paid, owed, ...)` and the existing `get_bill_by_token(p_token text)`.
- Produces: `get_bill_by_token` returning, in addition to its current columns, `paid bigint` and `owed bigint` (owed = total minus paid, may be negative). The function is dropped and recreated because its return type changes; grants re-asserted (anon and authenticated execute, revoked from public), security definer, `search_path = ''`, same uniform empty result.

- [ ] **Step 1: Write failing tests** in `28_bill_by_token.test.sql`: after a charge and a partial payment (`post_payment`), the row has `paid` and `owed` that match `bill_summaries` for the same bill; a fully paid bill has `owed = 0`; an advance paid before billing gives `paid = total` and `owed = 0` for the first bill and `owed = total` for the next; all existing assertions still pass; update `plan()`.
- [ ] **Step 2: Run `pnpm db:reset && pnpm db:test`**; expect the new assertions to fail.
- [ ] **Step 3: Implement the migration.** Read `20261214000400_get_bill_by_token.sql` first and keep every behaviour (hash lookup, expiry and revocation checks, `opened_at` once, items and channels json, ordering), adding `paid` and `owed` from `public.bill_summaries` joined on the bill id (the function is security definer, so the view's invoker rights are the owner's; check org scoping).
- [ ] **Step 4: Run `pnpm db:reset && pnpm db:test && pnpm db:lint && pnpm db:advisors`**; expect all pass, advisors clean.
- [ ] **Step 5: Commit** `feat(db): get_bill_by_token returns paid and owed`.

---

### Task 2: The web bill shows what is owed

**Files:**
- Modify: `web/lib/data.ts`, `web/lib/strings.ts`, `web/components/BillView.tsx`, `web/lib/demo-data.ts` (demo bills get `paid: 0`)
- Test: `web/lib/data.test.ts`, and a pure helper test for the status label

**Interfaces:**
- Consumes: `get_bill_by_token` rows with `paid` and `owed` (Task 1).
- Produces: `BillData` gains `paid: number` and `owed: number`; helper `billStatus(bill: BillData): 'due' | 'paid' | 'advance'` exported from `web/lib/data.ts` or a small `web/lib/bill.ts`.

- [ ] **Step 1: Write failing tests**: `getBill` maps `paid` and `owed` to numbers (a bigint string works); `billStatus` returns `paid` when owed is 0, `advance` when owed is negative, `due` when positive; demo bills map to `due` with `owed = total`.
- [ ] **Step 2: Run `cd web && pnpm test`**; expect fail.
- [ ] **Step 3: Implement.** `BillView` shows the status: "Due ৳ X" with X from `owed`, "Paid" in the paid case, "Advance ৳ X" (absolute value) in the advance case; the month's total line stays. Add the strings in both languages. Replace the existing negative-total handling from the Phase 4 fixes if it overlaps, keeping its behaviour.
- [ ] **Step 4: Run `cd web && pnpm test && pnpm lint && pnpm build`**; expect pass.
- [ ] **Step 5: Commit** `feat(web): bill page shows what is owed`.

---

### Task 3: CI for web, functions and the Linux integration test

**Files:**
- Create: `.github/workflows/app.yml`

**Interfaces:**
- Produces three jobs: `web` (pnpm install in `web/`, `pnpm test`, `pnpm lint`, `pnpm build`), `functions` (root `pnpm install --frozen-lockfile`, `pnpm functions:test`), `integration` (Flutter 3.47.7 on Ubuntu with the Linux desktop packages `clang cmake ninja-build pkg-config libgtk-3-dev xvfb`, `flutter pub get`, `flutter gen-l10n`, `xvfb-run flutter test integration_test -d linux`).

- [ ] **Step 1: Write the workflow.** Triggers: `pull_request` and `push` on `main`, each with `paths` filters (`app/**`, `web/**`, `supabase/functions/**`, `package.json`, `pnpm-lock.yaml`, `pnpm-workspace.yaml`, `.github/workflows/app.yml`); jobs use the same checkout, `pnpm/action-setup@v4` and Node 22 setup as `db.yml`; Flutter via `subosito/flutter-action@v2` with the same version as `ios-build.yml`.
- [ ] **Step 2: Check it.** Validate the YAML parses (`python3 -c "import yaml,sys; yaml.safe_load(open(...))"`), run the `web` and `functions` job commands locally and confirm they pass, and run `xvfb-run flutter test integration_test -d linux` locally if `xvfb` can be installed (apt mirrors are reachable); if it cannot run here, say so in the report and leave the job as written.
- [ ] **Step 3: Commit** `ci: web, functions and linux integration test`. The pull request run is the real check; note any failure it shows.

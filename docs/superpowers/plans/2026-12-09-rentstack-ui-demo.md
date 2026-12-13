# RentStack Development Plan: UI first, then production

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

## Context

The project folder holds an architecture/UX document and a design system (tokens, 10 React components, writing rules). There is no app code. You asked to **first get the full app UI working with demo data, then build the production app step by step**.

That order also helps validation: the demo is the clickable prototype the architecture doc wants for owner interviews and caretaker timing tests, which run alongside the build.

**Goal:** A complete, bilingual, clickable RentStack (owner, caretaker, tenant app, tenant web bill page) on demo data, built so each screen later switches to a real backend without being rewritten.

**Architecture:** Screens talk only to repository interfaces. Phase 0 implements them in memory; later phases replace them one at a time with Supabase implementations. Money rules live in the demo repository now and move into Postgres functions later, with the same test cases.

**Tech stack:** Flutter 3.47.7 / Dart 3.13.5, Riverpod, go_router, Flutter gen-l10n; Next.js (React) for the tenant web page. Later: Supabase (Postgres, RLS, Auth, Storage), drift, a Node/TypeScript worker.

**Spec:** `RentStack — Architecture, User Flow, Design System & UX Recommendations.md`, plus `RentStack/` (`tokens.json`, `ux-guidelines.md`, `writing-and-localisation.md`, `components/*/README.md`).

---

## Status (9 December 2026)

**Phase 0 is complete** on branch `feat/ui-demo`: 185 app tests and 10 web tests pass, the rent loop passes on a Linux build, and the release APK runs on a Samsung SM-A528B.

Still open from "Verification": the manual walkthrough in Bangla at 130% font and the hand-off to one owner and one caretaker.

**UI redesign** (9–12 December 2026), on `feat/ui-redesign` (pull request 1): green-on-white tokens, natural light and dark palettes, flat buttons, floating bottom bar with crossfading tab pages, month-bills row, back-gesture flow, one centred column on wide screens. 297 app tests pass.

**Phase 1 (backend foundation) is complete** (12 December 2026): schema, access rules, audit log and a pgTAP suite (613 tests, CI green); see `docs/superpowers/plans/2026-12-12-phase-1-backend-foundation.md` and `supabase/README.md`.

Also on the branch: `supabase_flutter` initialised at startup (nothing reads from it), the tenant web pages calling Supabase functions when configured, and a teammate's iOS build workflow.

**Phase 2 (sign-in and property) is built** (12 December 2026), on `feat/phase-2-sign-in`: phone or email code sign-in, roles and invites from the database, buildings, units and tenancies on Supabase; see `docs/superpowers/plans/2026-12-12-phase-2-sign-in-and-property.md`.

**Phase 3 (the ledger) is built** (13 December 2026), on `feat/phase-3-ledger`; see `docs/superpowers/plans/2026-12-13-phase-3-ledger.md`.

**Phase 4 (billing and SMS) is built** (14 December 2026), on `feat/phase-3-ledger-hbprka`; see `docs/superpowers/plans/2026-12-14-phase-4-billing-and-sms.md`. The exit gate, "a real tenant opens a bill from an SMS", is not met yet: it needs an SMS provider that delivers in Bangladesh and the hosted project (migrations applied, `app.bill_base_url` set, `deliver-sms` deployed). Everything up to the provider is built and was run locally with the log-only provider; not verified: the link opened in the web app, tenant sign-in in the app, integration and live app tests, and `supabase functions serve` (see the Phase 4 plan).

**Next:** the hosted project (apply migrations, choose an SMS provider), then Phase 5 (payments and receipts), with owner interviews alongside. Full plan: `docs/superpowers/plans/2026-12-13-remaining-phases-5-8-and-hosted-setup.md`.

### Where the build differs from the tasks below

The task text is kept as written. These decisions override it:

- `UiStatus` lives in `domain/status.dart`.
- `ConfirmRow.onConfirm` is nullable; it also takes `disabledReason` and `primary`.
- `BillItem` is `(kind, amount, note)` so labels can be translated.
- `preview()` returns a `Future`; `watchTenancies()` and `watchUnits({buildingId})` were added; `createBuilding` takes per-unit rents.
- Overpayment, including a discount on a paid bill, is held as an advance and applied to the next bill. Phase 3's ledger must match.
- Auth screens share one file; onboarding is one screen with three steps; one More screen serves all roles.
- Undo sits in the collapsed claim row, not a snackbar.
- Owner home shows the latest billed month.
- The staff PIN lock wraps every staff screen, not only the tabs.
- Disabled buttons use muted colours, not 40% opacity, which was unreadable on a phone.
- Sending bills: a "month bills" row on Home and Money (not sent yet · N ready, or sent to N) opens the billing run; there is no fixed Send button.
- Back gesture: tab to first tab, then "press back again to exit"; forms with typed text ask before closing.
- Tab pages crossfade with a 24 px slide (`RsTabPages`); the bottom bar animates first and tells the router one frame later.
- Next.js `cacheComponents` is off; revisit in Phase 4.

### Deferred minor issues

- Switching role does not re-lock caretaker mode or ask for the PIN.
- Bangla dates use Bangla digits even when amounts are set to Latin digits.
- The receipt screen has no own-tenant check; Phase 1 enforces tenant isolation for tenancies, units and properties, and Phase 5's receipts table must carry the same check.
- The web pages call Supabase functions (`get_receipt_by_token`, `submit_payment_claim`) that are not in `supabase/migrations/`; bring them under migrations in Phase 5. `submit_payment_claim` must accept channel `rocket` (the bill page offers it and `payment_channels` allows it).

---

## Part 1: Roadmap

| Phase | Delivers | Replaces demo part | Exit gate | Est. (solo) |
|---|---|---|---|---|
| **0. UI demo** | All MVP screens, Bangla + English, working rent loop on demo data | — | Loop runs end to end; no overflow in Bangla at 200% text | 3–4 wk |
| 1. Backend foundation | Schema, RLS helpers, pgTAP role matrix, audit triggers, CI | — | Cross-organization access tests all denied | 2 wk |
| 2. Sign-in and property | Phone OTP, organization, building and units | `PropertyRepository` | An owner creates a real building on a phone | 1.5 wk |
| 3. Tenancy and ledger | Tenancies, charge templates, double-entry posting functions | tenancy methods | Every journal entry sums to zero; Phase 0 money tests pass against Postgres | 2–3 wk |
| **Validation gate** | Interview results, 3 paid pre-orders, lawyer review of "owner is payee" | — | Fewer than 3 owners pay → stop and rethink before Phase 4 | alongside 0–3 |
| 4. Billing and SMS | Billing run, SMS adapter (2 providers), signed bill links, live web page | `BillingRepository` | A real tenant opens a bill from an SMS | 2 wk |
| 5. Claims and receipts | Claims, confirmation, server-rendered Bangla PDF receipts | `PaymentRepository` | Duplicate TrxID rejected; conjuncts render correctly in PDF | 2 wk |
| 6. Owner reporting | Collection report, unpaid list, CSV export | report queries | Totals match the ledger | 0.5 wk |
| 7. Staff offline and maintenance | drift outbox, sync, photo upload, app PIN | `IssueRepository` | Airplane-mode cash entry syncs exactly once | 2 wk |
| 8. Pilot hardening | Crash reporting, backup/restore drill, low-end device testing, consent records, breach runbook | — | One building completes a full rent month | 1–2 wk |

**Total: about 16–19 weeks.** Each of Phases 1–8 gets its own detailed plan when it starts.

**Not in MVP:** marketplace, payment gateways, accountant/security roles, visitor log, NID capture, proration, chat.

### Fix these in later phases (found while reading the files)

1. **Phase 1/3:** the doc caches balances in a materialized view. Postgres materialized views cannot enforce RLS. Use `security_invoker` views; add caching only if measured slow.
2. **Phase 5:** "Undo for 10 seconds" conflicts with an immutable ledger. Delay the commit by 10 s (Phase 0 does this); anything later is a reversal entry.
3. **Phase 5:** enforce unique `(organization_id, channel, trx_id)` in the database, not just the app.
4. **Phase 4:** store only hashes of bill-link tokens, with expiry and revocation.
5. **Phase 1:** the doc cites an original spec by section number (4.1, 9.2, 13.4). It is not in the folder; add it before writing RLS if you have it.

---

## Part 2: Phase 0, the UI demo

## Global Constraints

- Money is `int` poisha everywhere. Never `double`.
- Lakh grouping in both languages (`৳ 1,25,000`); zero poisha hidden; Bangla digits are a user setting.
- A negative balance reads "Advance ৳ 5,000" / "অগ্রিম ৳ ৫,০০০", never a minus sign.
- Every user-facing string has a key in `app_en.arb` and `app_bn.arb`. No hard-coded text. Bangla is the default locale; address the user as আপনি.
- Colours, spacing, radius and type come from `RentStack/tokens.json`. No hex values in feature code. Light and dark themes.
- Exactly one primary (`action` colour) button per screen. Max 4 bottom-nav tabs per role.
- Status is always word + icon + colour. Touch targets at least 48 dp.
- Sentence case, verb-first buttons, no exclamation marks, no emoji.
- A receipt never appears before a payment is confirmed.
- Demo "today" is 2026-12-09, injected through a clock provider; no `DateTime.now()` in features.
- `RentStack/` is read-only source material.

## Review Focus

1. Bangla at 200% text on a 360×640 screen: nothing clips or overflows (Tasks 4, 5, 13).
2. Bangla digits typed into amount, phone or TrxID fields are accepted and normalised (Tasks 2, 5).
3. Partial payment shows "Partly paid"; overpayment shows an advance (Task 6).
4. Double-tapping Confirm, or reusing a TrxID, never creates a second receipt (Tasks 6, 8).
5. A tenant with no phone number is named in the billing-run summary, not silently skipped (Task 9).

## File structure

```
rentstackv2/
  docs/superpowers/plans/        this plan
  RentStack/                     design system (unchanged)
  app/
    lib/
      main.dart
      app/                       app widget, router, role shells, settings
      core/                      money, digits, phone, clock
      design/                    tokens, theme, widgets/ (one file per component)
      domain/                    models.dart, repositories.dart
      data/demo/                 demo_store.dart, demo_seed.dart
      features/                  auth/ onboarding/ owner/ billing/ staff/ tenant/ issues/
      l10n/                      app_en.arb, app_bn.arb
    assets/fonts/
    test/                        mirrors lib/
    integration_test/
  web/                           Next.js: /b/[token], /r/[token]
```

Every task follows: write the failing test → run it, see it fail → implement → run `flutter test` and `flutter analyze`, both clean → commit.

---

### Task 1: Project scaffold

**Files:** Create `.gitignore`, `app/` (`flutter create --platforms=android,web,linux app`), `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md` (copy of this plan).

- [x] `git init` at `rentstackv2/`
- [x] Create the Flutter project; `flutter pub add flutter_riverpod go_router intl` and `flutter_localizations` from the SDK
- [x] Replace the counter test with `testWidgets('app boots', ...)` asserting `find.text('RentStack')`
- [x] Verify `flutter test` passes and `flutter analyze` reports no issues; commit `chore: scaffold app`

### Task 2: Money, digits and phone

**Files:** Create `app/lib/core/{money,digits,phone,clock}.dart`; tests in `app/test/core/`.

**Produces:**
- `typedef Poisha = int;`
- `enum DigitStyle { latin, bangla }`
- `({String text, bool negative}) formatTaka(Poisha value, {DigitStyle digits = DigitStyle.latin})`
- `String toLatinDigits(String input)`, `String toBanglaDigits(String input)`
- `Poisha? parseTaka(String input)`
- `String? normalizePhone(String input)` returns E.164 or null; `String displayPhone(String e164)`
- `final clockProvider = Provider<DateTime Function()>(...)`

- [x] Tests:
```dart
expect(formatTaka(12500000).text, '৳ 1,25,000');
expect(formatTaka(2250050).text, '৳ 22,500.50');
expect(formatTaka(12500000, digits: DigitStyle.bangla).text, '৳ ১,২৫,০০০');
expect(formatTaka(-500000), (text: '৳ 5,000', negative: true));
expect(parseTaka('২৮,৫০০'), 2850000);
expect(parseTaka('abc'), isNull);
for (final s in ['01712-345678', '1712345678', '০১৭১২৩৪৫৬৭৮']) {
  expect(normalizePhone(s), '+8801712345678');
}
expect(normalizePhone('0171234'), isNull);
expect(displayPhone('+8801712345678'), '01712-345678');
```
- [x] Implement (mirror `formatTaka` in `RentStack/components/bundle.js`; mobile rule `^1[3-9]\d{8}$` after stripping `+880`/`0`)
- [x] Commit `feat: money, digit and phone utilities`

### Task 3: Theme, fonts and localisation

**Files:** Create `app/lib/design/{tokens,theme}.dart`, `app/lib/l10n/*.arb`, `app/l10n.yaml`, `app/assets/fonts/*.ttf`.

**Produces:** `RsColors`, `RsSpacing`, `RsRadius` (`ThemeExtension`s, one field per token, camelCase); `ThemeData rsTheme({required Brightness brightness, required Locale locale})`; `context.rs` (colours) and `context.l10n` extensions.

- [x] Fonts: Flutter cannot load the bundled `.woff2`. Decompress them locally to TTF (`woff2_decompress`); declare Noto Sans Bengali with Inter as `fontFamilyFallback`. If the tool is missing, ask before installing or downloading.
- [x] Tests: light `action == Color(0xFFA84A22)`, dark `action == Color(0xFFF0936A)`; `bn` theme `bodyMedium` size 15 with height 24/15; `en` size 14 with height 20/14
- [x] Implement from `tokens.json`; seed ARB files with the vocabulary table in `writing-and-localisation.md`
- [x] Add a test that both ARB files have identical key sets
- [x] Commit `feat: design tokens, theme and localisation`

### Task 4: Display components

**Files:** Create `app/lib/design/widgets/{rs_button,status_chip,amount_text,bill_card,unit_grid}.dart`; tests alongside.

**Produces:**
- `enum UiStatus { upcoming, paid, confirmed, due, partial, waiting, overdue, notMatched, vacant, occupied, noticeGiven, underRepair, info }`
- `RsButton({required String label, VoidCallback? onPressed, RsButtonVariant variant, bool block, String? disabledReason})`
- `StatusChip(UiStatus status, {String? detail})`
- `AmountText(Poisha value, {AmountSize size})`
- `BillCard({required String unit, String? tenant, required String period, required Poisha amount, required UiStatus status, String? statusDetail, VoidCallback? onTap})`
- `UnitGrid({required List<GridFloor> floors, required ValueChanged<String> onTapUnit})` with `GridFloor(String label, List<(String code, UiStatus status)> units)`

- [x] Tests: each `UiStatus` renders a non-empty label **and** an icon in both locales; `AmountText(-500000)` shows "অগ্রিম ৳ 5,000" in `bn`; `UnitGrid` tile semantics label is "4B, Paid"; a disabled button shows its reason; no overflow for `BillCard` and `UnitGrid` at 360 wide, `bn`, text scale 2.0
- [x] Implement to match each `components/<Name>/README.md`
- [x] Commit `feat: display components`

### Task 5: Input and action components

**Files:** Create `app/lib/design/widgets/{phone_field,claim_sheet,confirm_row,receipt_card,sync_banner}.dart`; tests alongside.

The React versions of these are English-only with no handlers and no cash variant. Build the Flutter versions from the READMEs: localised, with callbacks.

**Produces:**
- In `domain/models.dart` (Task 6 extends this file): `enum PayChannel { bkash, nagad, rocket, bank, cash }`, `ClaimInput({PayChannel channel, String? trxId, String? paidTo, Poisha amount})`, `Receipt(number, billId, claimId, amount, paidOn, channel, trxId?, remaining)`
- `PhoneField({required ValueChanged<String?> onChanged, String? initial})`
- `ClaimSheet({required Poisha amountDue, required List<PayChannel> channels, required ValueChanged<ClaimInput> onSubmit, String? error})`
- `ConfirmRow({required String unit, required String tenant, required ClaimInput claim, required DateTime time, Poisha? billAmount, required VoidCallback onConfirm, required ValueChanged<String> onReject})`
- `ReceiptCard({required Receipt receipt, required String unit, required String building})`
- `enum SyncState { offline, failed, synced }`
- `SyncBanner({required SyncState state, int count, VoidCallback? onRetry})`

- [x] Tests: choosing Cash swaps the TrxID field for "Paid to"; Bangla digits in amount submit as poisha; TrxID is uppercased with digits normalised; empty TrxID on bKash blocks submit with an inline fix-it message; ConfirmRow with claim < bill shows the remaining amount; "Doesn't match" requires a reason; all five fit 360 wide, `bn`, scale 2.0
- [x] Implement
- [x] Commit `feat: input components`

### Task 6: Domain, repositories and demo data

**Files:** Create `app/lib/domain/{models,repositories}.dart`, `app/lib/data/demo/{demo_store,demo_seed}.dart`; `app/test/data/`.

**Produces:**
- Models: `Building(id, name, area)`, `Unit(id, buildingId, code, floor, rent, occupancy)`, `Tenancy(id, unitId, tenantName, phone?, rent, serviceCharge, dueDay, advance)`, `Bill(id, tenancyId, period, dueDate, items, paid, sentAt?)` with `total`, `BillItem(label, amount)`, `Claim(id, billId, input, submittedAt, state, rejectReason?)` (`Receipt` exists from Task 5), `Issue(id, unitId, category, note?, photoPath?, state)`
- `PropertyRepository`: `watchBuildings()`, `watchUnits(buildingId)`, `createBuilding(name, area, floors, unitsPerFloor, defaultRent)`, `updateUnitRent(unitId, rent)`, `saveTenancy(Tenancy)`, `watchTenancy(unitId)`
- `BillingRepository`: `watchBills({DateTime? period, String? tenancyId})`, `BillingPreview preview(DateTime period)`, `Future<BillingResult> send(DateTime period)` where `BillingResult(int sent, List<Tenancy> missingPhone)`, `addAdjustment(billId, label, amount)`
- `PaymentRepository`: `watchClaims({ClaimState? state})`, `Future<Claim> submitClaim(billId, ClaimInput)` (throws `DuplicateTrxException`), `Future<Receipt> confirmClaim(claimId)`, `rejectClaim(claimId, reason)`, `Future<Claim> recordCash(String billId, Poisha amount, String collectedBy)`, `watchReceipts({String? billId})`
- `IssueRepository`: `watchIssues({String? unitId})`, `report(unitId, category, note, photoPath)`, `advance(issueId, IssueState)`
- `UiStatus billStatus(Bill, List<Claim>, DateTime today)`; order: paid → waiting → overdue → partial → upcoming → due
- Providers: `propertyRepoProvider`, `billingRepoProvider`, `paymentRepoProvider`, `issueRepoProvider`

`recordCash` returns a claim, not a receipt: cash goes through the same owner confirmation as any other payment.

**Seed:** "Rahman Villa", Uttara Sector 7; floors 1–4 × units A–C; 10 occupied, 2 vacant; unit 4B bill total 2850000; one tenancy without a phone; November bills with 2 unpaid (overdue); December bills not yet sent; 2 claims waiting; 3 issues.

- [x] Tests:
  - confirm full claim → bill `paid`, receipt `remaining == 0`
  - confirm 2000000 of 2850000 → `partial`, `remaining == 850000`
  - confirm 3350000 of 2850000 → `paid`, `remaining == -500000`
  - `confirmClaim` twice → same receipt number, one receipt
  - same channel + TrxID (any case) twice → `DuplicateTrxException`; allowed again after the first is rejected
  - no receipt exists for a submitted or rejected claim
  - submitted claim → status `waiting`, even past the due date
  - `send` returns the phoneless tenancy in `missingPhone`; sending twice creates no duplicate bills
- [x] Implement in memory with broadcast streams
- [x] Commit `feat: domain model and demo data`

### Task 7: App shell, demo sign-in and onboarding

**Files:** Create `app/lib/app/{app,router,shells,settings}.dart`, `features/auth/{language,phone,otp,role_picker}_screen.dart`, `features/onboarding/{building,units_grid,rents}_screen.dart`.

**Produces:** `enum Role { owner, staff, tenant }`; routes `/welcome`, `/signin`, `/onboarding`, `/owner/{home,units,money,more}`, `/staff/{today,issues,record,more}`, `/tenant/{home,bills,issues,more}`; `settingsProvider` (locale, digits, theme, role, demo offline).

Demo sign-in accepts any valid phone and any 6-digit code, then offers a role picker. The More tab has "Switch role" and "Reset demo data".

- [x] Tests: first launch is Bangla; each role shows exactly its four tabs per `ux-guidelines.md`; onboarding with 4 floors × 3 units creates 12 units and lands on owner home
- [x] Implement (onboarding is 3 steps: building → floors × units grid → rent per unit)
- [x] Commit `feat: app shell, sign-in and onboarding`

### Task 8: Owner home, confirmation and receipts

**Files:** Create `features/owner/home_screen.dart`, `features/billing/{bill_detail,receipt}_screen.dart`.

Layout follows "Owner home" in `ux-guidelines.md`: period, collected vs billed with progress bar and freshness, "Needs you" claims, unpaid units (overdue first), one sticky primary action.

- [x] Tests: unpaid list orders overdue before due; confirming a claim shows an Undo snackbar for 10 s, and Undo leaves no receipt; after 10 s the receipt exists and the collected total rises; two quick taps create one receipt; "Everyone has paid for December." appears when nothing is unpaid
- [x] Implement; the confirm is committed when the 10 s window closes. Disable it when demo offline is on, with "Needs internet to confirm"
- [x] Commit `feat: owner home and payment confirmation`

### Task 9: Units, tenancy, billing run and reports

**Files:** Create `features/owner/{units_screen,unit_sheet,tenancy_form,money_screen,report_screen,more_screen,payment_channels_screen,staff_list_screen}.dart`, `features/billing/{billing_run_screen,adjustment_sheet}.dart`.

- [x] Tests: units toggle switches Occupancy ↔ Payment tiles; tapping a tile opens the unit sheet; billing run shows a preview before anything sends; after send, summary names the tenant with no phone and offers "Add now"; an adjustment adds a second line and never edits the original; monthly report totals equal the sum of its rows
- [x] Implement
- [x] Commit `feat: units, billing run and reports`

### Task 10: Staff mode

**Files:** Create `features/staff/{pin_lock,today_screen,record_cash_screen,more_screen}.dart`, `features/issues/{report_issue_screen,issue_list_screen,issue_detail_screen}.dart`.

Today has two large tiles (Record cash, Report issue) above a task list. The UX guide also shows a Visitor tile, but the MVP table cuts the visitor log, so it is left out.

- [x] Tests: 4-digit PIN gates staff mode and re-locks after 5 minutes idle (use the injected clock); recorded cash appears in the owner's "Needs you"; offline toggle shows `SyncBanner` with the queued count and clears on reconnect; issue form is photo → category → optional note
- [x] Implement (photo is a bundled placeholder in the demo; real camera arrives in Phase 7)
- [x] Commit `feat: staff mode and issues`

### Task 11: Tenant app screens

**Files:** Create `features/tenant/{home_screen,bills_screen,more_screen}.dart`; reuse bill detail, receipt, issue screens and `ClaimSheet`.

- [x] Tests: home shows amount owed before any other text; submitting a claim changes the bill to "Waiting for owner" and shows no receipt; tenant sees only their own bills and issues; a rejected claim shows the owner's reason
- [x] Implement
- [x] Commit `feat: tenant screens`

### Task 12: Tenant web bill page

**Files:** Create `web/` with `pnpm create next-app` (TypeScript, App Router): `app/b/[token]/page.tsx`, `app/r/[token]/page.tsx`, `lib/{money,demo-data,strings}.ts`, `components/`; copy `tokens.css`, `components/bundle.css` and fonts from `RentStack/`.

Write typed TSX components using the existing `rs-*` classes; do not load `bundle.js` (global React, English-only).

**Produces:** `formatTaka(poisha: number, digits?: 'latin'|'bangla')`; `getBill(token: string): DemoBill | null`.

- [x] Vitest: same four `formatTaka` cases as Task 2; unknown token → "link expired" page; `/r/[token]` for an unconfirmed payment → not found
- [x] Implement in order: amount and due date → line items → owner's payment channels with copy buttons → "I've paid" sheet → "Waiting for owner". Bangla default with an English toggle
- [x] Verify `pnpm build` succeeds and `/b/demo` fits a 360 px viewport
- [x] Commit `feat: tenant web bill page`

The web page has its own demo data; it connects to the app in Phase 4.

### Task 13: End-to-end test and demo polish

**Files:** Create `app/integration_test/rent_loop_test.dart`, `app/test/layout_sweep_test.dart`, `README.md`.

- [x] Layout sweep: pump every route at 360×640, text scale 2.0, in `bn` and `en`, light and dark; expect no exceptions
- [x] Rent loop test: owner sends December bills → switch to tenant → submit bKash claim → switch to owner → confirm → wait 10 s → tenant sees receipt
- [x] Add empty, loading (skeleton) and error states per the `ux-guidelines.md` table wherever the sweep or a walkthrough shows a blank screen
- [x] README: how to run app and web, a 5-minute demo script for owner interviews, and three timed caretaker tasks (target under 30 s each)
- [x] `flutter build apk --release` and `flutter build web` succeed; commit `feat: demo ready`

---

## Verification (Phase 0 done when)

```bash
cd app && flutter analyze && flutter test
```
```bash
cd app && flutter test integration_test -d linux
```
```bash
cd web && pnpm test && pnpm build
```

Then manually: run on an Android phone, walk the demo script in Bangla at 130% system font, and hand it to one owner and one caretaker.

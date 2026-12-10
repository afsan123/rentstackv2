# RentStack — Architecture, User Flow, Design System & UX Recommendations

Dec 9, 2026 · @Afsan Chowdhury

## Verdict

Build RentStack as a building-operations tool for small and mid-size owners first, record payments that already happen (cash and personal bKash/Nagad) instead of processing them, and defer the public marketplace until managed buildings generate real vacancy supply. The spec is unusually careful on security and privacy, but it describes two products, seven roles and 40 P0 requirements — roughly a funded team's first year, not an MVP.

The five decisions that matter most:

| # | Decision | Recommendation | Confidence |
| --- | --- | --- | --- |
| 1 | Product scope | Management first; marketplace becomes a "publish this vacancy" button on a managed unit in v2, not a standalone portal | High |
| 2 | Money movement | RentStack never holds or routes rent in MVP. Tenants pay the owner's own channel; RentStack records, matches and receipts. Gateway checkout later, with each owner as the merchant | High |
| 3 | Backend | Supabase (Postgres + RLS + Auth + Storage) as the system of record, plus one small worker service for payments, PDFs and SMS | Medium-high |
| 4 | Finance model | Double-entry ledger with integer poisha; invoices and payments are documents that post entries, not balance fields | High |
| 5 | Tenant channel | Tenants should not need the app. SMS link to a light web page for bills, payment claims and receipts; app is optional | Medium |

The single biggest gap in the spec is that it treats manual payment as a fallback. In practice it is the main flow, so the core loop should be: bill goes out by SMS → tenant pays the owner's number → tenant (or caretaker) submits a payment claim with the transaction ID → owner confirms in one tap → receipt goes out.

## Spec critique

The spec's engineering principles are sound; its scope and its model of how rent actually moves in Bangladesh are not.

**Keep as written**

- Hard separation between private operations data and a curated public listing projection (sections 9.2, 25).
- Provider-verified payment status only, idempotency keys, unique provider transaction IDs (10.5, 14.3).
- Immutable financial history corrected by adjustments, not edits (9.2).
- The RLS checklist: FORCE RLS, WITH CHECK, non-owner DB role, adversarial cross-tenant tests (13.4).
- Honest non-goals: no escrow, no title verification, no lending (1.2).

**Scope is too wide (high confidence)**

- 40 requirements are tagged P0 across six domains, 14 of them in the marketplace alone.
- The roadmap adds up to 19–28 weeks for a full team. For a solo or two-person build, plan on roughly double.
- Seven roles at launch. A pilot building realistically needs three: owner/manager, caretaker, tenant. Accountant and security are permission presets, not separate experiences, until a customer asks.
- Listing moderation (MKT-13) needs a human ops queue every day. That is a staffing commitment, not a feature.

**Wrong or missing for the local market**

| Gap | Why it matters | Fix | Confidence |
| --- | --- | --- | --- |
| Manual payment treated as fallback | Small landlords commonly take cash or personal-number transfers (validate in interviews); a personal-number flow needs no merchant account but has to be checked by transaction ID by hand ([driver notes](https://packagist.org/packages/amdadulhaq/bd-payment-laravel)) | First-class `payment_claim` entity: tenant submits channel + TrxID + amount + screenshot; owner confirms | High |
| RentStack as collector | Unlicensed payment aggregation is an offence under the Payment and Settlement Systems Act 2024 ([Dhaka Tribune](https://www.dhakatribune.com/business/420801/bb-warns-against-22-unauthorized-online-payment)) | Owner is always the payee; gateways run under the owner's own merchant account or a licensed PSO | High |
| Utilities and service charge | Local tools sell on rent plus service charges and utility bills per flat ([HisabPlus](https://hisabplus.com/property-management-software-bangladesh)) | Charge templates per unit: rent, service charge, gas, water, electricity (fixed or meter reading) | High |
| Advance rent | Advances adjusted against rent over months are common (validate in interviews) | Ledger liability account "advance held", auto-applied per bill | Medium |
| NID handling | Final PDPO limits cross-border handling of NID, biometrics and date of birth ([Financial Express](https://thefinancialexpress.com.bd/national/no-mandatory-data-localisation-in-final-pdpo)) | Store no NID numbers or images in MVP; keeps hosting outside Bangladesh viable | High |
| Bangla PDF receipts | Bengali conjuncts need OpenType shaping; a font alone is not enough ([bengali\_pdf](https://pub.dev/packages/bengali_pdf)) | Render receipts server-side with a shaping engine (headless Chromium or Typst), test conjuncts | High |
| Number format | BDT is read with lakh grouping (৳ 1,25,000); spec only says "localized formatting" | Lakh grouping in both locales; Bangla digits optional per user | High |
| Webhooks assumed | Nagad and personal-number flows have no server push; some drivers only poll ([driver notes](https://packagist.org/packages/amdadulhaq/bd-payment-laravel)) | Reconcile by scheduled status query, treat webhooks as a speed-up | Medium |
| Pricing of RentStack itself | No subscription or plan model anywhere in the spec | Add `plans` and per-organization entitlements before pilot billing | High |

## Recommended system architecture

Use Supabase as a modular monolith in the database, with one worker service for everything that touches the outside world. That fits a Flutter-first solo build and still honours every security rule in the spec.

&#91;embedded content: RentStack system architecture · clients, Supabase, worker, providers\]

Clients never hold the service key: the app and web pages go through RLS, and only the worker uses the service role.

| Layer | Choice | Why | Confidence |
| --- | --- | --- | --- |
| Mobile client | Flutter, Riverpod, go\_router, drift for an offline outbox, supabase\_flutter | Matches the spec (11.1) and your existing stack; drift gives a real offline queue for staff mode | High |
| Tenant and public web | Small server-rendered site (Next.js or Astro) reading Postgres | SMS links must open fast without an app; listings need search indexing and link previews, which Flutter web handles poorly | Medium-high |
| System of record | Supabase Postgres with RLS, Auth, Storage | One place for data, authorization and files; RLS is native, matching section 13 | Medium-high |
| Business logic | Postgres functions for posting bills, confirming payments and allocating (one transaction each) | Money rules live next to the constraints that protect them; app and worker call the same function | High |
| Async work | pg\_cron plus a queue table, drained by the worker | Billing runs, reminders, PDFs and reconciliation need retries; Edge Functions suit webhooks, not long jobs | Medium |
| Region | Mumbai or Singapore; benchmark from Dhaka first | Both regions exist ([Supabase](https://supabase.com/docs/guides/platform/regions)); one Dhaka team measured 85–120 ms round trips to Singapore ([case study](https://dev.to/tenbyte233/how-i-reduced-latency-by-40-using-regional-cloud-setup-37gh)) | Medium |

The spec's suggested Dio + REST `/api/v1` layer is not needed on day one. Use typed Postgres RPCs for writes and RLS-protected selects for reads, and publish an OpenAPI contract only when a third party or a web console needs it.

## Data, ledger and security architecture

Make the ledger the source of truth and every balance a derived number; make the database, not the app, decide who sees what.

**Money**

- Store every amount as `BIGINT` poisha (1 taka = 100 poisha). The spec leaves this open; close it now. API sends integers, client formats.
- One currency column per row (`BDT`), checked by constraint, so multi-currency is a migration later rather than a rewrite.

**Ledger shape**

| Table | Role |
| --- | --- |
| `ledger_accounts` | Per tenancy: receivable, advance held, deposit held; per organization: rent income, service-charge income, cash-in-hand, owner channel (one per bKash/bank account) |
| `journal_entries` | One business event: bill posted, payment confirmed, advance applied, adjustment, reversal. Immutable after insert |
| `journal_lines` | Debit/credit rows; a deferred constraint trigger rejects any entry whose lines do not sum to zero |
| `invoices`, `invoice_items` | The document a tenant sees; posting it writes one journal entry |
| `payment_claims` | Tenant- or staff-submitted evidence: channel, TrxID, amount, paid-at, screenshot. States: submitted → confirmed / rejected / duplicate |
| `payments`, `payment_allocations` | Created only on confirmation (manual) or verified provider status (gateway); allocation posts to the ledger |

Tenant balance, arrears and the rent roll are queries over `journal_lines`, cached in a materialized view refreshed after each posting. That gives correct partial payments, overpayments and advances without status-field bugs.

**Authorization model**

- Memberships and property scopes live in tables. Do not copy scopes into JWT claims: claims survive until token expiry, and the spec requires immediate revocation (4.1).
- Two `STABLE SECURITY DEFINER` helpers with a fixed `search_path` carry every policy: `has_org_role(org_id, roles[])` and `has_property_perm(property_id, perm)`. Index `member_property_scopes(user_id, property_id)`.
- Permissions are named capabilities (`finance.read`, `finance.write`, `tenant.pii.read`, `ops.task`, `security.log`), and roles are presets of capabilities. This lets you ship three roles and add accountant/security later without new policies.
- Context switching (tenant who is also staff) is a client-side active context plus a server check; never a merged permission set.

**Public projection**

- Put marketplace output in a separate schema (`public_api`) holding a denormalized `listing_public` table written by trigger when a listing is approved. The anonymous role gets `SELECT` on that table only.
- Coarsen location in the projection itself (area, not road/house) so a leak cannot come from a forgotten column.

**Audit and testing**

- Trigger-based `audit_logs` on finance, tenant and permission tables; revoke `UPDATE`/`DELETE` from every application role.
- pgTAP test matrix: every role × every table × select/insert/update/delete, plus cross-org IDs in bodies and filters. Run it in CI on each migration.
- Service role key exists only in the worker; the Flutter app never holds it.

## Bangladesh integrations

Launch with zero payment-provider dependency, add gateways per owner after pilot, and design data storage around the PDPO's narrow restricted categories.

**Payments, in rollout order**

| Phase | Channel | How it works | Verification | Notes |
| --- | --- | --- | --- | --- |
| MVP | Cash, personal bKash/Nagad, bank transfer | Bill shows the owner's number/account and a reference (unit code + month). Tenant pays, then submits a claim | Owner or accountant confirms the TrxID against their own statement | No merchant account needed; likely matches how small owners collect today (confirm in interviews) |
| v2 | SSLCommerz (or another licensed PSO) | Owner's own store ID; hosted checkout covers cards, bKash, Nagad, Rocket and bank transfer | Signed IPN, then the Order Validation API ([SSLCommerz docs](https://developer.sslcommerz.com/)) | One integration covers most channels; fees and onboarding to confirm directly |
| v2+ | bKash Tokenized Checkout direct | Owner's merchant credentials; saved agreement means repeat payments skip number entry and OTP ([bKash terms](https://www.bkash.com/page/tokenized_checkout)) | Execute/query API; SNS-style webhooks with signature check ([bkash-rs](https://docs.rs/crate/bkash-rs/latest/source/README.md)) | Best repeat-payment UX for monthly rent; onboarding includes sandbox validation and UAT ([integration steps](https://bkash-nextjs.vercel.app/doc.pdf)) |
| Later | Nagad direct | Merchant API with RSA keys; callback then verify by payment reference ([example client](https://pypi.org/project/nagadpy/)) | Server-side verify call | Schedule status polling; do not depend on push |

Regulatory line: operating a payment service without a Bangladesh Bank licence breaches Section 4(2) of the Payment and Settlement Systems Act 2024, and Bangladesh Bank publicly named 22 unlicensed aggregators in September 2026 ([Dhaka Tribune](https://www.dhakatribune.com/business/420801/bb-warns-against-22-unauthorized-online-payment)). RentStack must never pool tenant money in its own account. Confidence: high. Confirm the exact boundary with a lawyer before v2.

**SMS and OTP**

- Use a BTRC-compliant A2P aggregator with a registered masking sender ID; Bangladesh separates branded "masking" from numeric "non-masking" SMS ([Telerivet](https://www.telerivet.com/blog/bangladesh-sms-compliance-btrc-masking)). BTRC cancelled certificates of 22 A2P providers in 2026 ([MEA Tech Watch](https://meatechwatch.com/2026/03/03/btrc-cancels-certificates-of-22-a2p-sms-service-providers-over-noncompliance/)), so keep two providers behind an adapter.
- Budget around Tk 0.15–0.20 per SMS as a planning figure from one vendor's list price ([ServerBD](https://serverbd.net/sms-server-bangladesh)); a bill + reminder + receipt cycle is 3–4 SMS per unit per month.
- Wire OTP through Supabase Auth's custom SMS hook so the provider stays swappable.

**Data protection (PDPO 2025)**

- The Personal Data Protection Ordinance took effect on 6 November 2025 ([Digital Policy Alert](https://digitalpolicyalert.org/event/38600-president-implemented-personal-data-protection-ordinance-2025-ordinance-no-61-of-2025)); the government states organisations get 18 months to comply ([Financial Express](https://thefinancialexpress.com.bd/national/no-mandatory-data-localisation-in-final-pdpo)).
- Cross-border limits apply to a narrow set: NID, biometrics, voter rolls, date of birth and core banking identifiers ([Financial Express](https://thefinancialexpress.com.bd/national/no-mandatory-data-localisation-in-final-pdpo)). If RentStack stores none of these, hosting in Mumbai or Singapore is workable. Confidence: medium; the ordinance was amended in 2026, so get counsel to read the current text.
- Build consent records (purpose, timestamp, version) and a breach-notification runbook from day one; both are cheap now and painful later.

**Maps and location**

- Skip map search in MVP, as the spec suggests. Maintain an internal area dictionary (city → area → sub-area such as Uttara Sector 7) with Bangla and English aliases; search on it instead of geocoding.
- Store an optional pin per building for staff directions only; never expose it publicly.

## User flows

Rebuild every journey around the monthly rent loop: it is the only flow that runs in every building every month, so it decides retention.

&#91;embedded content: Monthly rent loop · tenant, owner or staff, RentStack\]

Cash collected by a caretaker enters the same confirmation step as a tenant claim, so the owner signs off every taka once. Overdue reminders stop the moment a claim is submitted, not when it is confirmed, so tenants who have paid are not chased.

**Changes to the spec's other journeys**

| Journey (spec section) | Spec version | Recommended version | Why |
| --- | --- | --- | --- |
| Owner onboarding (6.1) | 8 steps incl. staff invites, tenant import and payment setup before the dashboard | 3 steps to value: building → floors × units grid with rent per unit → home screen. Tenants, staff and payment details are prompted later, one card at a time | Value appears in the first session; every extra step before it loses owners |
| Monthly rent cycle (6.2) | Accountant-driven, gateway or manual, then reconciliation | Auto-scheduled run on the due day minus 3, preview shown to owner by push, one-tap "send bills"; claims and confirmations as above | Most owners have no accountant; the run should happen even if nobody opens the app |
| Maintenance (6.3) | Tenant opens app → category → description → photos | Photo first, category second, description optional. Tenant can also report through the bill link page | Faster on low-end phones; reaches tenants who never install the app |
| Listing publish (6.4) | 11 steps with moderation | v2: unit marked vacant → "Advertise this unit?" → rent and photos prefilled → publish. Managed units skip manual review; only standalone listings queue | Supply comes from real vacancies; moderation load drops |
| Renter enquiry (6.5) | Sign-in, enquiry, viewing request with state machine | v2: phone-verified enquiry form, owner gets SMS; viewing scheduler waits for demand | The 7-state viewing model is premature before a single listing exists |
| Move-in (new) | Not covered | Enquiry accepted → create tenancy from listing → record advance → first bill | Closes the loop between marketplace and management, which is the product's moat |

## UI design system

Keep the spec's evergreen-and-paper direction, but design it around three things: money that reads at a glance, Bangla that never clips, and statuses that work without colour.

**Colour tokens** (all text pairs checked at WCAG AA or better)

| Token | Hex | Use | Contrast |
| --- | --- | --- | --- |
| `ink` | #14211C | Body text, amounts | 15.3:1 on `paper` |
| `ink-muted` | #5E6B64 | Labels, secondary text | 5.1:1 on `paper` |
| `paper` | #F7F5F0 | App background | — |
| `surface` | #FFFFFF | Cards, sheets | — |
| `stone` | #E6E1D6 | Dividers, disabled fills | — |
| `evergreen` | #1F4D3F | App bar, primary structure, selected nav | 9.6:1 with white text |
| `action` | #A84A22 | The one primary button per screen | 5.7:1 with white text |
| `paid` | #1F6B3F on #E5F2E8 | Paid, confirmed | 5.6:1 |
| `due` | #8A5A00 on #FBF1DC | Due soon, claimed, waiting | 5.3:1 |
| `overdue` | #9B1C17 on #FBE9E7 | Overdue, rejected, urgent | 7.0:1 |
| `info` | #2F5D8A on #E7F0F8 | Notices, neutral system states | 6.0:1 |

**Typography**

- Bangla: Noto Sans Bengali (OFL, full conjunct coverage). Latin and figures: Inter, with tabular numerals (`tnum`) for every amount column.
- Bundle both fonts in the app; do not load from a CDN on a 3G connection.
- Line height 1.5 for Bangla body text versus 1.4 for English, so matras and conjuncts never clip. Set it per locale in the theme, not per widget.
- Scale (sp): 12 caption · 14 body · 16 body-large · 20 title · 24 headline · 32 amount-hero. Test at 130% system font size in Bangla.

**Money and numbers**

- One `AmountText` widget everywhere: ৳ symbol, lakh grouping (৳ 1,25,000), optional Bangla digits (৳ ১,২৫,০০০), poisha hidden when zero.
- Negative balances read as "advance ৳ 5,000", not a minus sign; tenants and owners misread minus signs on receipts.
- Search and input accept both digit sets and normalise on entry.

**Status language** (icon + word + colour, never colour alone)

| Object | States shown to users |
| --- | --- |
| Bill | Upcoming · Due · Overdue · Partly paid · Paid |
| Payment claim | Waiting for owner · Confirmed · Not matched |
| Maintenance | New · Assigned · In progress · Done · Closed |
| Unit | Vacant · Occupied · Notice given · Under repair |
| Listing | Draft · In review · Live · Paused · Let |

**Core components**

- `UnitGrid`: floors as rows, units as tiles coloured by occupancy or payment state. This is the building home screen; owners think in floors.
- `BillCard` and `ReceiptCard`: same layout in app, SMS web page and PDF, so a printed receipt matches the screen.
- `ClaimSheet`: channel picker (bKash / Nagad / Rocket / bank / cash), TrxID field with format hints, amount prefilled, optional screenshot.
- `PhoneField`: fixed +880, accepts 01XXXXXXXXX or 1XXXXXXXXX, normalises to E.164.
- `SyncBanner`: shows queued offline actions and last-synced time.
- `ConfirmRow`: swipe or tap-to-confirm for owners clearing a list of claims.

Define tokens once in a `ThemeExtension` and mirror them as CSS variables for the web pages, so the app, tenant links and receipts stay identical.

## UX analysis by role

Adoption will be won or lost on two people the spec under-weights: the caretaker, who does the daily data entry, and the tenant, who will not install another app to pay rent.

| Role | Job to be done | Biggest friction in the spec | Fix | Confidence |
| --- | --- | --- | --- | --- |
| Owner (often older, khata-based) | "Who hasn't paid, and how much is in my hand this month?" | Portfolio dashboard with charts and date ranges; \~10-step onboarding before any value | Home = this month's collection bar + list of unpaid units + claims to confirm. Onboard in under 10 minutes: building → floors × units grid → type rent per unit → done; tenants later | High |
| Manager / caretaker | Log payments, issues and visitors while walking the building | Separate caretaker, security and manager experiences; forms that assume typing | One staff mode with big tiles: Record cash, Log issue (photo first), Visitor in/out. Works offline, syncs later | High |
| Accountant | Close the month and explain every taka | Spec is strong here; risk is building it before anyone asks | Ship as a capability preset over the owner finance views; CSV export of the ledger; build reconciliation UI only when gateways arrive | Medium |
| Tenant | Know what is due, pay the usual way, get proof | App install + OTP sign-in just to see a bill | SMS with a signed short link to a web bill page: amount, owner's payment details, "I've paid" claim button, receipt download. App is optional for maintenance and notices | Medium-high |
| Prospective renter | Find a real, available place fast | Marketplace competes with established classifieds on day one; stale listings are the category's main complaint ([Dhaka Tribune](https://www.dhakatribune.com/bangladesh/dhaka/422978/the-problem-with-finding-a-home-online-in-dhaka)) | Only list units managed in RentStack, so availability comes from the occupancy record rather than owner memory; show "vacancy confirmed X days ago" | Medium |

**Cross-cutting UX rules**

1. One primary action per screen, in the thumb zone, using the `action` colour; everything else is secondary.
2. Show the next step after every save ("Bill sent to 12 tenants. 3 have no phone — add now?").
3. Every money screen states the period and freshness: "December 2026 · updated 2 min ago".
4. Bangla is the default for staff and tenant surfaces; owners choose at onboarding.
5. Never block on network for staff actions: queue, show `SyncBanner`, resolve conflicts server-side by append-only events.
6. Shared phones are common among staff: require a 4-digit app PIN on staff mode and auto-lock after 5 minutes.
7. Lock-screen notifications say "New update from RentStack", never amounts or names (keeps NOT-02).

**Where the marketplace UX is strong once built**

The Dhaka Tribune report describes outdated ads, contact details sold for credits, and refunds paid back as credits rather than cash ([Dhaka Tribune](https://www.dhakatribune.com/bangladesh/dhaka/422978/the-problem-with-finding-a-home-online-in-dhaka)). A free-to-enquire marketplace fed by live occupancy data answers each of those complaints directly. That is the real moat, and it only exists after the management side has buildings in it.

## Revised MVP scope and build order

The MVP is one loop done well: a pilot building bills, collects, confirms and receipts a full month without the owner opening a khata.

| Area | In MVP | v2 (after 3+ pilot buildings run 2 cycles) | Cut or defer |
| --- | --- | --- | --- |
| Roles | Owner/manager, staff (caretaker), tenant | Accountant and security presets | Prospective-renter accounts |
| Property | Building, floors, units grid, unit status | CSV import, documents | Commercial-only attributes beyond a free-text field |
| Tenancy | Tenant name + phone, rent, due day, advance, charge template | Lease documents, expiry alerts | NID capture, police-form export |
| Billing | Monthly batch with preview, rent + service charge + utilities, adjustments | Penalties, escalation rules | Proration engine |
| Payments | Cash entry, payment claims, owner confirmation, receipts (SMS link + PDF) | One PSO gateway under owner's merchant account | Refunds via provider, settlement reconciliation |
| Operations | Maintenance request with photo, assign, status, close | Inspections, staff task checklists | Visitor/incident log |
| Comms | SMS bills, reminders, receipts; in-app notices | WhatsApp templates | Chat |
| Marketplace | None | "Publish vacancy" from a vacant managed unit, web listing page, enquiry form | Standalone listings, moderation queue, viewing scheduler |

**Build order (solo developer, estimates)**

1. Schema, RLS helpers, pgTAP role matrix, audit triggers — 2 weeks.
2. Phone OTP, organization, building + units grid — 2 weeks.
3. Tenancy, charge templates, ledger posting functions — 2–3 weeks.
4. Billing run with preview, SMS send, tenant web bill page — 2 weeks.
5. Payment claims, confirmation, receipts (server-rendered Bangla PDF) — 2 weeks.
6. Owner home, unpaid list, monthly collection report — 1 week.
7. Staff mode with offline queue, maintenance requests — 2 weeks.
8. Pilot hardening: crash reporting, backup/restore drill, Bangla device testing — 1–2 weeks.

Total: about 14–16 weeks to a pilot-ready management MVP. Confidence: medium; it assumes full-time focus and no gateway work. The spec's marketplace phase (4–6 weeks for a team) moves to after pilot evidence.

## Risks and what to validate before code

The largest risk is commercial, not technical: low-cost local tools already sell rent and service-charge tracking, so RentStack needs a sharper reason to switch.

| Risk | Evidence | Validation test (before building) | Kill or pivot signal |
| --- | --- | --- | --- |
| Owners won't pay a subscription | Local competitors exist, including HisabPlus and one-off packages listed around ৳ 35,000 ([HisabPlus](https://hisabplus.com/property-management-software-bangladesh), [BDStall](https://www.bdstall.com/details/housebuildingapartment-rent-management-software-146844/)) | 15–25 owner interviews (spec 2.3) plus a paid pre-order or deposit from 3 pilot buildings | Fewer than 3 owners pay anything up front |
| Tenants won't submit claims | Untested behaviour | Paper/WhatsApp concierge pilot for one month: caretaker collects TrxIDs, you key them in | Claim rate below half of digital payments after reminders |
| Caretaker data entry stalls | Single point of failure per building | Shadow two caretakers for a day; time each task on a clickable prototype | Any daily task takes more than 30 seconds |
| Payment regulation | PSSA 2024 enforcement against unlicensed aggregators ([Dhaka Tribune](https://www.dhakatribune.com/business/420801/bb-warns-against-22-unauthorized-online-payment)) | One-hour lawyer review of the "owner is payee" model and claim flow | Counsel says confirmation records create licensing exposure |
| Data law drift | PDPO amended in 2026; localisation debate ongoing ([CCIA](https://ccianet.org/wp-content/uploads/2026/04/CCIA-Views-on-Bangladeshs-Personal-Data-Protection-Ordinance.pdf)) | Counsel confirms which categories RentStack holds; keep a region-migration runbook | Tenant phone/name classified as restricted |
| Marketplace pull | Bproperty shut down, leaving a gap ([Future Startup](https://futurestartup.com/?p=49478)); new entrants such as Property64 are moving in ([bdnews24](https://bdnews24.com/business/uwr7k38zly)) | Track vacancies per pilot building per quarter; that is the supply ceiling | Under 1 vacancy per building per quarter across pilots |
| Scope creep | 40 P0 items in the spec | Freeze the MVP table above; anything new needs a pilot owner asking for it twice | Any v2 item started before two clean rent cycles |

**Open questions for interviews**

- [ ] How many owners hold tenant advances, and how are they adjusted month to month?
- [ ] Is electricity billed by sub-meter reading, prepaid meter, or included in rent?
- [ ] Which channel do tenants actually use today: cash, personal bKash, Nagad, bank?
- [ ] Who keeps the record now: owner, caretaker, or a relative managing for an owner abroad?
- [ ] Do owners need a tenant-information export for local police registration, and would they want RentStack to store that data?

## Sources

- [Dhaka Tribune — Outdated rental listings leave Dhaka tenants wasting time and money](https://www.dhakatribune.com/bangladesh/dhaka/422978/the-problem-with-finding-a-home-online-in-dhaka)
- [Dhaka Tribune — BB warns against 22 unauthorized online payment platforms](https://www.dhakatribune.com/business/420801/bb-warns-against-22-unauthorized-online-payment)
- [The Financial Express — No mandatory data localisation in final PDPO](https://thefinancialexpress.com.bd/national/no-mandatory-data-localisation-in-final-pdpo)
- [Digital Policy Alert — PDPO 2025, Ordinance No. 61](https://digitalpolicyalert.org/event/38600-president-implemented-personal-data-protection-ordinance-2025-ordinance-no-61-of-2025)
- [CCIA — Views on Bangladesh's PDPO (April 2026)](https://ccianet.org/wp-content/uploads/2026/04/CCIA-Views-on-Bangladeshs-Personal-Data-Protection-Ordinance.pdf)
- [SSLCOMMERZ Developer Arena](https://developer.sslcommerz.com/)
- [bKash Tokenized Checkout terms](https://www.bkash.com/page/tokenized_checkout)
- [bkash-rs README (API surface, webhooks)](https://docs.rs/crate/bkash-rs/latest/source/README.md)
- [bKash PGW onboarding steps](https://bkash-nextjs.vercel.app/doc.pdf)
- [bd-payment-laravel driver notes](https://packagist.org/packages/amdadulhaq/bd-payment-laravel)
- [nagadpy](https://pypi.org/project/nagadpy/)
- [Telerivet — Bangladesh SMS, BTRC and masking](https://www.telerivet.com/blog/bangladesh-sms-compliance-btrc-masking)
- [MEA Tech Watch — BTRC cancels 22 A2P SMS certificates](https://meatechwatch.com/2026/03/03/btrc-cancels-certificates-of-22-a2p-sms-service-providers-over-noncompliance/)
- [ServerBD SMS pricing](https://serverbd.net/sms-server-bangladesh)
- [Supabase regions](https://supabase.com/docs/guides/platform/regions)
- [Tenbyte — Dhaka to Singapore latency case study](https://dev.to/tenbyte233/how-i-reduced-latency-by-40-using-regional-cloud-setup-37gh)
- [bengali\_pdf (HarfBuzz shaping for Bengali)](https://pub.dev/packages/bengali_pdf)
- [HisabPlus property management](https://hisabplus.com/property-management-software-bangladesh)
- [BDStall rent management software listing](https://www.bdstall.com/details/housebuildingapartment-rent-management-software-146844/)
- [Future Startup — Property64](https://futurestartup.com/?p=49478)
- [bdnews24 — Property64 launch](https://bdnews24.com/business/uwr7k38zly)

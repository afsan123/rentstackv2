# RentStack

Building operations for owners, caretakers and tenants in Bangladesh. The core
loop: a bill goes out by SMS, the tenant pays the owner directly, the tenant or
caretaker records it, the owner confirms, and a receipt goes out. RentStack
records payments and never holds the money.

## Status

**Phase 0 (UI demo) is complete.** Every MVP screen works in Bangla and English
on in-memory demo data. Nothing is sent anywhere, and closing the app resets it.
The design has since been reworked: flat buttons, a floating bottom bar with
smooth tab switching, natural light and dark palettes, a month-bills row instead
of a fixed send button, a back gesture that steps back and asks before leaving,
and a layout that holds on tablets and wide windows.

**Phase 1 (backend foundation) is complete:** the database schema, access rules
and a test suite that proves every cross-organization access is denied
([`supabase/`](supabase/README.md)), checked by CI on every pull request. The
tenant web pages read a bill or receipt from the Supabase project when it is
configured, and fall back to demo data when it is not ([`web/`](web/README.md)).

**Phase 2 (sign-in and property) is built, on `feat/phase-2-sign-in`:** people
sign in with a phone code, or an email code until an SMS provider that delivers
in Bangladesh is chosen. Their roles come from the database, a new owner's first
building creates the organization, and caretakers and managers join by invite.
Buildings, units and tenancies are read and written in Supabase. Bills, payments
and issues are still demo-only, so a signed-in account shows them empty. Demo
mode is unchanged and is what every test uses
([`app/README.md`](app/README.md), [`docs`](docs/superpowers/plans/2026-12-12-phase-2-sign-in-and-property.md)).

iOS: a CI workflow builds an unsigned iPhone IPA
([`.github/workflows/ios-build.yml`](.github/workflows/ios-build.yml)).

**Phase 3 (the ledger) is built, on `feat/phase-3-ledger`:** double-entry
books per tenancy in Postgres. Charges, adjustments and payments are posted by
functions only, every entry sums to zero, the books are append-only, and an
overpayment is held as an advance and used by the next charge. A tenant's
advance in the app now comes from the ledger. Bills, claims and receipts that
use it arrive in Phases 4 and 5
([`docs`](docs/superpowers/plans/2026-12-13-phase-3-ledger.md)).

Next: Phase 4, billing and SMS, alongside owner interviews. See the
[roadmap](docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md).

## What's here

| Path | What it is |
| --- | --- |
| [`app/`](app/README.md) | Flutter app: owner, caretaker and tenant |
| [`web/`](web/README.md) | Next.js tenant bill and receipt pages (the SMS link) |
| `RentStack/` | Design system: tokens, components, UX and writing rules |
| `RentStack — Architecture, ….md` | Product and architecture spec |
| `docs/superpowers/plans/` | Development plan and roadmap |
| [`CLAUDE.md`](CLAUDE.md) | Rules for anyone (or any agent) changing the code |

## Requirements

Flutter 3.47.7 (Dart 3.13.5), Node 26 and pnpm 12. These are the versions the
project was built with. The database tests also need Docker or rootless Podman;
see [`supabase/README.md`](supabase/README.md).

## Run it

App, on a connected phone or desktop:

```bash
cd app && flutter run
```

Install a release build on an Android phone (USB or wireless debugging on):

```bash
cd app && flutter build apk --release && flutter install --release
```

Web:

```bash
cd web && pnpm install && pnpm dev
```

Web demo links: `/b/demo` (bill) and `/r/demo-paid` (receipt).

## Test it

```bash
cd app && flutter analyze && flutter test
```

```bash
cd app && flutter test integration_test -d linux
```

```bash
cd web && pnpm test && pnpm lint && pnpm build
```

```bash
pnpm install && pnpm db:start && pnpm db:reset && pnpm db:test && pnpm db:lint && pnpm db:advisors
```

## Using the demo

Sign in with any valid mobile number and any six digits, then pick a role.
Caretaker PIN: `1234`. **More → Switch role** changes who you are, and
**More → Reset demo data** starts over. The demo date is fixed at 9 December 2026.

Back gesture: on a tab other than the first it returns to the first tab; on the
first tab (and on Welcome) the first back shows "Press back again to exit"; a
half-filled form asks before closing.

## Five-minute demo for owner interviews

1. **Owner → Home.** "Who hasn't paid?" Two overdue units, two payments waiting.
2. Tap **Confirm payment** on one. Point out Undo, and that the receipt only
   exists after the owner confirms.
3. Tap the **December 2026 bills** row under the totals, then **Send bills**. One
   tenant has no phone and is named, with **Add now**. Home then shows
   "Sent to 9 · 1 without a phone number".
4. **Switch role → Tenant.** The tenant sees what they owe and your bKash number.
   Tap **I've paid**, enter any TrxID.
5. **Switch role → Owner.** The claim is waiting. Confirm it, then show the
   receipt as the tenant.
6. Ask: *How do you do this today? What would you pay for it?*

## Timed caretaker tasks (target: under 30 seconds each)

| Task | Start at | Done when |
| --- | --- | --- |
| Record ৳ 18,500 cash from unit 1B | Today | "Sent to the owner to confirm" appears |
| Report a water leak with a photo | Today | "Issue reported" appears |
| Mark the stair light issue as assigned | Issues | The chip reads "Assigned" |

Write down the time and where they hesitated.

## Not real yet

- SMS sending (phone codes work only for the test numbers on a local stack until
  a provider is chosen; email codes work) and signed bill links
- Saved bills, payments and issues: they stay demo-only until Phases 3 to 5. The
  web pages read the Supabase project only where it has the bill and receipt
  functions the pages call, which are not yet in the repository's migrations
- The hosted Supabase project has none of our migrations yet; a signed-in build
  needs a local stack (see `app/README.md`) until the hosted project is set up
- The camera and the offline queue (simulated by **More → Simulate offline**)
- PDF receipts

## Known issues

- Switching role does not re-lock caretaker mode or ask for the PIN.
- Bangla dates show Bangla digits even when amounts are set to 0–9.
- The receipt screen does not check which tenant is viewing. No screen links to
  another tenant's receipt, but the backend must enforce this.

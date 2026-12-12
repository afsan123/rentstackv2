# RentStack

Building operations for owners, caretakers and tenants in Bangladesh. The core
loop: a bill goes out by SMS, the tenant pays the owner directly, the tenant or
caretaker records it, the owner confirms, and a receipt goes out. RentStack
records payments and never holds the money.

## Status

**Phase 0 (UI demo) is complete.** Every MVP screen works in Bangla and English
on in-memory demo data. Nothing is sent anywhere, and closing the app resets it.

**Phase 1 (backend foundation) is complete:** the database schema, access rules
and a test suite that proves every cross-organization access is denied
([`supabase/`](supabase/README.md)). The app does not use it yet.

Next: Phase 2, sign-in and property, alongside owner interviews. See the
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
project was built with.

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

## Using the demo

Sign in with any valid mobile number and any six digits, then pick a role.
Caretaker PIN: `1234`. **More → Switch role** changes who you are, and
**More → Reset demo data** starts over. The demo date is fixed at 9 December 2026.

## Five-minute demo for owner interviews

1. **Owner → Home.** "Who hasn't paid?" Two overdue units, two payments waiting.
2. Tap **Confirm payment** on one. Point out Undo, and that the receipt only
   exists after the owner confirms.
3. Tap **Send December 2026 bills → Send bills.** One tenant has no phone and is
   named, with **Add now**.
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

- Sign-in, SMS sending and signed bill links
- Saved data: the app and the web page each have their own demo data
- The camera and the offline queue (simulated by **More → Simulate offline**)
- PDF receipts

## Known issues

- Switching role does not re-lock caretaker mode or ask for the PIN.
- Bangla dates show Bangla digits even when amounts are set to 0–9.
- The receipt screen does not check which tenant is viewing. No screen links to
  another tenant's receipt, but the backend must enforce this.

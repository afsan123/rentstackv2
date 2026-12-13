# RentStack app

Flutter app for the three roles. Demo mode runs on in-memory data; live mode
signs in through Supabase and reads buildings, units and tenancies from it (see
[Demo and live](#demo-and-live)). Payments and issues are demo-only; billing runs on Supabase in live mode.
Setup and demo instructions are in the [root README](../README.md).

## Layout

| Folder in `lib/` | Responsibility |
| --- | --- |
| `app/` | App widget, router, bottom-nav shells, settings, joined screen data |
| `core/` | Money, digits, phone numbers, clock |
| `design/` | Tokens, theme, shared widgets: `RsButton`, `RsNavDock` (bottom bar), `RsTabPages` (tab crossfade), `RsColumn` (wide-screen column), `back_guards.dart` |
| `domain/` | Models, bill status rules, repository interfaces, sign-in (`auth.dart`) and accounts (`account.dart`) |
| `data/` | `demo/` in-memory backend, `auth/` sign-in and account repositories, `supabase/` property repository and the empty stand-ins, and the Riverpod providers |
| `features/` | Screens: `auth`, `onboarding`, `owner`, `billing`, `issues`, `staff`, `tenant` |
| `l10n/` | English and Bangla strings |

## Replacing the demo backend

Writes and streams go through the four interfaces in
`lib/domain/repositories.dart`. `DemoStore` implements all of them, and
`lib/data/providers.dart` binds each to a provider, so a real implementation can
replace one at a time.

A few places still read demo data directly and need a real source:

- `demoTenancyId` and `demoStaffName` (who is signed in)
- `data/demo/demo_profile.dart` (owner's payment accounts, staff list)
- `demoStoreProvider` for the offline simulation and **Reset demo data**

## Money rules

These live in `DemoStore` and `domain/status.dart`, and the database must
reproduce them. `test/data/demo_store_test.dart` is the reference.

- A payment claim is not money until the owner confirms it. Cash recorded by the
  caretaker is a claim too.
- Confirming twice yields one receipt.
- A TrxID cannot be reused on the same channel unless the earlier claim was
  rejected.
- Paying too much, or discounting an already-paid bill, creates an advance that
  is applied to the next bill.
- Posted bills are never edited; a correction is a new line.
- Bill status order: paid, waiting, overdue, partly paid, upcoming, due.

The 10-second Undo delays the confirm call; nothing is written until it ends.

## Tests

| Path | Covers |
| --- | --- |
| `test/core/`, `test/data/` | Formatting and money rules |
| `test/design/` | Widgets, theme, matching translation keys |
| `test/app/` | Screen behaviour for each role |
| `test/layout_sweep_test.dart` | Every route at 200% text on 360×640, both languages and themes, plus a small phone, a tablet and a wide window |
| `test/app/back_test.dart` | The back gesture: tabs, exit hint, sign-in, forms |
| `test/app/dock_test.dart`, `tab_pages_test.dart` | Bottom bar and tab page transitions |
| `test/app/auth_test.dart`, `account_test.dart` | Phone and email sign-in, errors, the signed-out redirect, roles, invites, first building |
| `test/live/` | Whole round trip against a local Supabase; skipped unless configured |
| `integration_test/` | Bill → claim → confirm → receipt |

Add new routes to the layout sweep.

## Supabase

The project URL and publishable key are in `lib/core/supabase_config.dart` (override with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`). Only the publishable key belongs in the app; never the secret key. 

### Demo and live

`appModeProvider` is `demo` or `live`. `main` picks live when Supabase starts and
`--dart-define=RENTSTACK_DEMO=true` is not set. Tests never initialise Supabase,
so they stay on demo (any six digits sign in; the three roles are listed).

In live mode: sign-in is `SupabaseAuthRepository` (phone or email code), roles and
invites are `SupabaseAccountRepository`, and buildings, units and tenancies are
`SupabasePropertyRepository`. Billing is `SupabaseBillingRepository`: preview,
send (`run_billing`, then the `deliver-sms` function so the outbox is retried
on every send), and reading bills back from the ledger. Payments are
`SupabasePaymentRepository` (claims, confirm, reject, cash, receipts); issues use
`EmptyIssueRepository` until Phase 7, so a real account never sees demo data. The
router sends a signed-out person to welcome.

Run against a local stack (see `supabase/README.md`), with the phone on USB:

```bash
adb reverse tcp:54321 tcp:54321
flutter run --dart-define=SUPABASE_URL=http://127.0.0.1:54321 \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=<publishable key from `pnpm exec supabase status`>
```

To try each role by hand, run `pnpm db:reset && pnpm db:dev-users` from the
repository root. It creates an owner, manager, caretaker and tenant who all sign
in with code `123456` (numbers in `supabase/README.md`). The script itself refuses
a second run until the next reset. The bill link it prints uses the default host
`rentstack.example/b`, which does not open the local web app unless that host is
swapped for the local web URL (`/b/<token>`) or `app.bill_base_url` is set. The tenant's advance
shown in the app comes from the ledger (`tenancy_balances`); its bill is made by the script; claims and
receipts are real but nothing seeds them; submit one from the bill page or the claim sheet.

The live test runs the whole round trip (sign in, build, read back, a stranger
is refused, an invite, billing a month, a charge and an overpayment) against that stack, and is skipped without the variables:

```bash
pnpm db:reset && pnpm db:start:api    # from the repository root
LIVE_SUPABASE_URL=http://127.0.0.1:54321 LIVE_SUPABASE_KEY=<publishable key> \
  flutter test test/live
```

It needs a freshly reset database each time (its test numbers become owners).
The billing step also needs `supabase functions serve deliver-sms` running with
`SMS_PROVIDER=log` (env var or `--env-file`); without it `sentAt` stays null and
the test fails.

# RentStack app

Flutter app for the three roles. Runs entirely on in-memory demo data (it
starts Supabase, but nothing reads from it yet).
Setup and demo instructions are in the [root README](../README.md).

## Layout

| Folder in `lib/` | Responsibility |
| --- | --- |
| `app/` | App widget, router, bottom-nav shells, settings, joined screen data |
| `core/` | Money, digits, phone numbers, clock |
| `design/` | Tokens, theme, shared widgets: `RsButton`, `RsNavDock` (bottom bar), `RsTabPages` (tab crossfade), `RsColumn` (wide-screen column), `back_guards.dart` |
| `domain/` | Models, bill status rules, repository interfaces |
| `data/` | `demo/` in-memory backend, and the Riverpod providers |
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
| `integration_test/` | Bill → claim → confirm → receipt |

Add new routes to the layout sweep.

## Supabase

The project URL and publishable key are in `lib/core/supabase_config.dart` (override with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`). Only the publishable key belongs in the app; never the secret key. Nothing reads from Supabase yet: screens use the in-memory repositories until Phase 2.

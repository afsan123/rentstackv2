# RentStack

Rent and building operations for Bangladesh. Currently a UI demo on in-memory
data; the database (Supabase, `supabase/`) is being built behind it.

- `app/` Flutter (Riverpod, go_router). See `app/README.md`.
- `web/` Next.js tenant pages. See `web/README.md` and `web/AGENTS.md`.
- `supabase/` database migrations and pgTAP tests. See `supabase/README.md`.
- `RentStack/` design system. Read-only source material.
- Spec: `RentStack — Architecture, User Flow, Design System & UX Recommendations.md`
- Roadmap: `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md`

## Verify

```bash
cd app && flutter analyze && flutter test
cd app && flutter test integration_test -d linux
cd web && pnpm test && pnpm lint && pnpm build
pnpm db:reset && pnpm db:test && pnpm db:lint && pnpm db:advisors   # see supabase/README.md
```

## Rules

- Money is `int` poisha. Never `double`.
- Lakh grouping (৳ 1,25,000). A negative balance reads "Advance ৳ 5,000".
- Every user-facing string goes in both `app_en.arb` and `app_bn.arb` (web:
  `lib/strings.ts`), then run `flutter gen-l10n`. Bangla is the default; use আপনি.
- Colours, spacing and radius come from the tokens. No hex values in features.
  `app/lib/design/tokens.dart` is the source of truth; keep
  `web/app/styles/tokens.css` in step by hand. `RentStack/` is the original
  design and no longer matches.
- Lists are `RsGroup` rows, not a card per item.
- One primary button per screen. At most four tabs per role. Buttons are
  `RsButton`: flat, no icons, no shadow, the same corner radius as inputs.
- Screens use `RsPage`. Wide screens get one centred column (`RsColumn`, 600);
  keep content inside it.
- Back handling: use `ExitOnDoubleBack` and `DiscardGuard` (`back_guards.dart`).
  Several guards hear the same blocked back, so each must check its own
  condition. Never change a widget's parent level when a flag flips (for
  example returning the child directly in one case and wrapping it in another):
  Flutter rebuilds it and its animation state is lost.
- Status is always word + icon + colour.
- Demo and live: `appModeProvider`. Tests and the demo never touch Supabase.
  Anything new that talks to Supabase goes behind a repository interface with a
  demo or empty implementation, and screens show only roles the database says
  the person has.
- Money in the books moves only through the ledger posting functions
  (`post_charges`, `post_adjustment`, `post_payment`). Never insert journal
  rows directly; fix mistakes with a new entry.
- No receipt before the owner confirms.
- Money in a bill is read from the ledger (`bill_summaries`), never stored on the bill.
- Bill-link tokens are stored hashed. The plain link is kept in `sms_outbox` only until the message is sent or its row is closed.
- The SMS provider must be set explicitly (`SMS_PROVIDER`, `log` locally); there is no default. `deliver-sms` is at least once.
- RentStack never holds or routes rent.
- Features get the date from `clockProvider` (fixed in the demo), not
  `DateTime.now()`.
- Don't `await stream.first` on a repository stream in UI code: it hangs under
  widget tests.
- New routes go in `test/layout_sweep_test.dart`.
- Database: never edit an applied migration; add a new one. A new table is not
  done until it has a row in `supabase/tests/database/90_matrix.test.sql`.
  `anon` holds no privilege on any table. A security-invoker function must not
  `insert ... returning` a row whose select policy looks the row up by id (it is
  not visible yet): make the id first. Postgrest `order()` defaults to
  descending; always pass `ascending`. Test for a null in an access check
  (`not coalesce(match, false)`), because `if not null` does not raise. Only the publishable key goes in the
  app or the web pages, never the secret key.

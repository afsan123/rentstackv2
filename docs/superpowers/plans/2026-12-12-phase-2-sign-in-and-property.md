# Phase 2: sign-in and property

**Status:** built on `feat/phase-2-sign-in` (13 December 2026). Local database
tests 725 pass; app tests 313 pass; a live test passes against a local stack.

Built as planned, with these differences:

- Staff invites carry the buildings the caretaker is given (`invites.property_ids`),
  because staff only see assigned properties; without it an invited caretaker
  saw nothing. The invite sheet lists the buildings, all ticked.
- `create_property` (migration 900) builds a building and its units in one step.
- Bills, payments and issues use `Empty*` repositories in live mode, so a real
  account never sees demo data.
- Not done: the hosted project has none of the migrations (needs its owner), a
  real SMS provider, tenant invites in the app (the database function exists),
  and re-locking the caretaker PIN when the role changes.

**Goal:** a real person signs in, creates or joins an organization, and sees
their own properties and units from the database. The demo stays for tests
and screenshots.

**Spec:** `RentStack — Architecture, User Flow, Design System & UX Recommendations.md`,
roadmap `2026-12-09-rentstack-ui-demo.md`, foundation `2026-12-12-phase-1-backend-foundation.md`.

## Decisions

- **Sign-in:** phone code first; email code as a fallback until an SMS
  provider that delivers in Bangladesh is chosen. Both end in the same
  session. Locally, phone codes are fixed test codes in `supabase/config.jsonc`
  (`auth.sms.test_otp`), and email codes arrive in the local Inbucket inbox.
  No provider account or secret is needed to build and test.
- **Role comes from the database, not from a picker.** `owner` and `manager`
  open the owner screens, `staff` the staff screens, and a tenant (linked to a
  tenancy) the tenant screens. A user with several roles picks one in More.
- **Joining is by invite.** An owner invites staff or a tenant by phone or
  email; the invitee signs in with that same phone or email and accepts. Only
  `create_organization` makes an owner (already built).
- **Demo mode stays.** `--dart-define=RENTSTACK_DEMO=true` (and every test)
  keeps the in-memory store and the role picker. The real build uses Supabase.
- **Repositories are swapped one at a time** (as the roadmap says). This phase
  swaps `PropertyRepository` only. Billing, payments and issues stay on the
  demo store until Phases 4 and 5, so a signed-in owner sees real buildings
  but demo bills. The sign-in flow must say nothing about that; the data
  mismatch is hidden by showing the money screens empty for real accounts
  until their phase lands.

## Tasks

1. **Auth config.** Enable phone and email OTP in `supabase/config.jsonc`
   with `test_otp` entries for two numbers; document the hosted-project
   steps (enable Email provider, choose SMS provider later) in
   `supabase/README.md`. Hosted dashboard changes are the user's.
2. **Invites (database).** New migration `…800_invites.sql`: table `invites`
   (org_id, role, phone or email, expiry, accepted_by), `create_invite` and
   `accept_invite` as security-definer functions with `search_path = ''`,
   executable by `authenticated` only. Accepting inserts the membership (or
   links the tenancy). Tests: owner and manager can invite, staff cannot,
   another org cannot read or accept, expired and reused invites fail.
   Add `invites` to `kind_expects` in `90_matrix.test.sql`.
3. **Auth in the app.** `AuthRepository` interface in `domain/` with a demo
   and a Supabase implementation; `sessionProvider` (stream of signed-in or
   not); router `redirect` sends signed-out users to welcome. Sign-in screen
   gets a phone / email switch; the code step is shared. Strings in both ARBs.
4. **Role and organization.** Provider that reads `memberships` and the tenant
   link and exposes the roles; `RoleScreen` shows only roles the user has;
   onboarding calls `create_organization` for a new owner; a "Join with an
   invite" step lists pending invites for the signed-in phone or email.
5. **Property from the database.** `SupabasePropertyRepository` implementing
   `PropertyRepository` (properties, units, tenancies). Streams refresh after
   each write and on resume; offline writes keep using the existing queue
   banner. Money stays poisha `int`.
6. **Done when:** `flutter analyze`, `flutter test`, the integration test and
   `pnpm db:test` all pass; a fresh local database lets a test user sign in
   with a test code, create an organization, add a building and see it after
   a restart; the release build runs on the phone.

## Out of scope

Marketplace (v2), real SMS delivery, billing/payments/issues data, push
notifications, deleting an account.

## Risks

- Tenant link: check how `tenancies` ties to a user in migration 400 before
  writing `accept_invite`; do not add a second link.
- The caretaker PIN lock should re-lock when the role changes (deferred
  issue in the roadmap); fix it here since roles now change for real.
- Rate limits: `auth.rate_limit.sms_sent` is 30 per hour locally; the sign-in
  screen must show "try again later" rather than a raw error.

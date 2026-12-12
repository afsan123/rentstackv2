# Database

Supabase Postgres, as plain SQL migrations plus a pgTAP suite. Money is `bigint`
poisha. Who may see what is decided here, by row-level security, not in the app.

## Run it

You need a container runtime that speaks the Docker API. With rootless Podman
(no sudo needed):

```bash
systemctl --user enable --now podman.socket
export DOCKER_HOST=unix:///run/user/$(id -u)/podman/podman.sock
pnpm install
pnpm db:start     # first run downloads the images
pnpm db:reset     # replays every migration from empty
pnpm db:test      # the pgTAP suite
pnpm db:lint
pnpm db:advisors  # Supabase security and performance advisors; must report nothing
```

With Docker, skip the first two lines (and add yourself to the `docker` group).

`pnpm db:start` runs only the database, which is all the tests need. To sign in
from the app, or run the live test, start the API too (gateway, sign-in, REST
and a mail inbox):

```bash
pnpm db:stop && pnpm db:start:api
```

Locally the sign-in codes are free: the numbers below always take code
`123456`, and email codes land in the inbox at
<http://127.0.0.1:54324>. This is set in `config.jsonc` (`auth.sms.test_otp`, and
`templates/code.html` puts the six digits in the email). Real SMS needs a
provider, which is set on the hosted project, never in this file.

To try every role on a phone, reset the database and run `pnpm db:dev-users`.
It sets up one organization with a building and creates these people through the
app's own flows (sign-in, invites). Run it once per reset; it refuses otherwise.

| Role | Number | Sees |
|---|---|---|
| Owner | 01729530153 | everything |
| Manager | 01334567890 | everything except owner-only settings |
| Caretaker | 01334567891 | the one building, no rent or phone numbers |
| Tenant | 01645879128 | their own unit (1A) and this month's bill |

`01970279556` also takes the code, and is used by the live test. These numbers
work only on the local stack.

### Hosted project (the person who owns it does this)

None of our migrations have been applied to the hosted project. Before an app
build can sign in against it: link and push the migrations
(`supabase link`, `supabase db push`), enable the Email provider, and replace the
"Magic Link" email template with the one in `templates/code.html` so the email
carries a code, not only a link. Phone sign-in additionally needs an SMS
provider that delivers in Bangladesh.

## What is where

| Path | |
|---|---|
| `templates/code.html` | The sign-in email: a six digit code, not only a link |
| `migrations/` | One file per change, applied in order. Never edit an applied migration; add a new one |
| `tests/database/00000-test-helpers.sql` | Test helpers (`tests.seed_two_orgs()`, `tests.authenticate_as()`, `tests.as_try()`) |
| `tests/database/10_helpers`, `12_identity`, `14_bootstrap`, `16_invites`, `18_create_property`, `20_integrity`, `22_ledger`, `30_audit` | Behaviour of each part |
| `tests/database/90_matrix.test.sql` | Every persona against every table and operation, plus cross-organization attacks |

## The ledger

`journal_entries` and `journal_lines` hold double-entry books for each tenancy
(debit positive, credit negative, bigint poisha). Nothing writes to them
directly; `post_charges(tenancy, month)`, `post_adjustment(tenancy, month,
reason, amount)` and `post_payment(tenancy, amount, ref)` do, for owners and
managers only. Postings are safe to repeat (a month is charged once; a payment
`ref` posts once). Every entry sums to zero, checked at commit. Rows cannot be
updated or deleted, and a tenancy with entries cannot be deleted. Corrections are
new entries. `tenancy_balances` shows what each tenancy owes and holds in
advance. Tenants read their own tenancy's entries; caretakers read none.

## Rules

- Authorization comes from tables (memberships, capability presets, property scopes), never from JWT claims. Remove a membership and access ends on the next request.
- Helpers that policies call live in the `private` schema, are `STABLE SECURITY DEFINER` with `set search_path = ''`, and check `auth.uid()` themselves.
- Every child row carries `org_id` and a composite foreign key to its parent.
- `anon` holds no privilege on any table.
- **A new table is not done until it has a row in `kind_expects` in `90_matrix.test.sql`.** The last tests in that file fail if a table is missing, if row-level security is off, or if `anon` holds any privilege.
- Test personas: `owner_a`, `manager_a`, `staff_a1` (scoped to A1), `staff_a2` (scoped to A2), `tenant_a`, `owner_b`, `staff_b`, `nobody`, `anon`.

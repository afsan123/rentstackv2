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

## What is where

| Path | |
|---|---|
| `migrations/` | One file per change, applied in order. Never edit an applied migration; add a new one |
| `tests/database/00000-test-helpers.sql` | Test helpers (`tests.seed_two_orgs()`, `tests.authenticate_as()`, `tests.as_try()`) |
| `tests/database/10_helpers`, `12_identity`, `14_bootstrap`, `20_integrity`, `30_audit` | Behaviour of each part |
| `tests/database/90_matrix.test.sql` | Every persona against every table and operation, plus cross-organization attacks |

## Rules

- Authorization comes from tables (memberships, capability presets, property scopes), never from JWT claims. Remove a membership and access ends on the next request.
- Helpers that policies call live in the `private` schema, are `STABLE SECURITY DEFINER` with `set search_path = ''`, and check `auth.uid()` themselves.
- Every child row carries `org_id` and a composite foreign key to its parent.
- `anon` holds no privilege on any table.
- **A new table is not done until it has a row in `kind_expects` in `90_matrix.test.sql`.** The last tests in that file fail if a table is missing, if row-level security is off, or if `anon` holds any privilege.
- Test personas: `owner_a`, `manager_a`, `staff_a1` (scoped to A1), `staff_a2` (scoped to A2), `tenant_a`, `owner_b`, `staff_b`, `nobody`, `anon`.

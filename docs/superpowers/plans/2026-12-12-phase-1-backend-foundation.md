# Phase 1: Backend Foundation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Supabase Postgres schema where the database, not the app, decides who sees what, proven by a pgTAP matrix that denies every cross-organization access.

**Architecture:** Supabase (local stack first) with plain SQL migrations. Two `STABLE SECURITY DEFINER` helpers in a non-exposed `private` schema carry every RLS policy. Authorization lives in tables (memberships, capability presets, property scopes), never in JWT claims, so revoking a member works on their next request. Audit triggers write an append-only log. Phase 0's Flutter app is untouched; nothing replaces a repository yet.

**Tech Stack:** Supabase CLI (npm `supabase`, pinned), Postgres 17 via the local Supabase stack (Docker), pgTAP via `supabase test db`, `supabase_test_helpers` (basejump, vendored), GitHub Actions.

**Spec:** `RentStack — Architecture, User Flow, Design System & UX Recommendations.md`, sections "Data, ledger and security architecture" and "Revised MVP scope and build order". Roadmap: `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md`, Phase 1.

## Status: built (12 December 2026)

Done and green locally: 613 pgTAP tests, `db:lint` and `db:advisors` clean. How the build differs from the tasks below:

- **Podman, not Docker.** Rootless Podman runs the local stack (`DOCKER_HOST` pointed at its socket); `supabase/README.md` has the commands. The `db:start` script leaves out services the database tests don't need.
- **Own test helpers** (`tests.uid`, `create_user`, `authenticate_as`, `as_try`, `seed_two_orgs`) instead of the vendored basejump package: fewer dependencies, about 80 lines.
- **Config file** is `supabase/config.jsonc` (CLI 3.6.0 writes JSONC, not TOML).
- **Caretaker name directory is a function**, `public.tenancy_directory()`, not a view: the advisor flags SECURITY DEFINER views as errors. Policies were also merged to one SELECT policy per table (migration `20261212000700_advisor_fixes.sql`).
- **Matrix** (`90_matrix.test.sql`) is data-driven: 9 personas (adds `staff_b`) × tables × 4 operations × both organizations, plus 8 named attacks and three guards (every table in the matrix, RLS on, `anon` holds no privilege). Deliberately granting `anon` read on `tenancies` makes it fail, as it should.
- **CI:** `.github/workflows/db.yml` runs on pull requests and is green. Getting there needed `packageManager` pinned in the root `package.json` and an advisor check (`supabase/advisors-check.mjs`) that reads findings from stdout and treats empty output as clean.
- **Note:** web commit `03dae53` calls Supabase RPCs (`get_bill_by_token`, `get_receipt_by_token`, `submit_payment_claim`) that exist on the hosted project but not in these migrations. Phases 4 and 5 must bring them under migrations.

## Global Constraints

- Money is `BIGINT` poisha; every money-bearing row has `currency text not null default 'BDT' check (currency = 'BDT')`; amounts are `>= 0` unless a column's doc says otherwise.
- Clients never hold the service key. Only the future worker uses the service role.
- Do not copy scopes or roles into JWT claims. Policies read tables.
- Helpers are `STABLE SECURITY DEFINER` with a fixed `search_path` (`set search_path = ''`) and live in schema `private`, which PostgREST does not expose.
- Permissions are named capabilities; roles are presets of capabilities. Roles shipped now: `owner`, `manager`, `staff`. Tenants are not members; they reach data through `tenancies.tenant_user_id`.
- Capabilities shipped now: `org.manage`, `property.write`, `tenant.pii.read`, `finance.read`, `finance.write`, `ops.task`. (`security.log` and the accountant/security presets are v2.)
- `UPDATE` and `DELETE` are revoked from every application role on `audit_logs`; it has no update or delete policy.
- Every migration is plain SQL, replays from empty with `supabase db reset`, and the pgTAP suite runs on each one in CI.
- Tenants never see another tenant's row or phone number; staff never see tenant phone numbers or rents (they get a name-only directory view).

## Review Focus

1. A child row whose `org_id` disagrees with its parent's (a unit in org A pointing at a property in org B) must be rejected by a composite foreign key, not by policy alone.
2. Deleting a membership removes access on the very next statement, with the same login session.
3. A signed-in user with no membership and no tenancy gets zero rows, not an error; `anon` gets nothing on every table.
4. A person who is staff in org A and a tenant in org B gets only what each role grants in its own org, never the union across orgs.
5. Bulk updates audit one row per changed row, and audit writes succeed when there is no signed-in user (migrations, service role) with `actor` null.

---

## File structure

| Path | Responsibility |
|---|---|
| `package.json` (repo root) | Pins the `supabase` CLI; scripts `db:start`, `db:stop`, `db:reset`, `db:test`, `db:lint` |
| `supabase/config.toml` | Created by `supabase init`; project id `rentstack`, Postgres major version 17 |
| `supabase/migrations/<ts>_core_identity.sql` | `org_role`, `capability` enums; `organizations`, `profiles`, `memberships`, `role_capabilities` |
| `supabase/migrations/<ts>_rls_helpers.sql` | `private.has_org_role`, `private.has_property_perm`, `private.is_tenant_of_unit`, `private.is_tenant_in_org` |
| `supabase/migrations/<ts>_property.sql` | `properties`, `units`, `member_property_scopes` with RLS |
| `supabase/migrations/<ts>_tenancies.sql` | `tenancies`, view `tenancy_directory` with RLS |
| `supabase/migrations/<ts>_audit.sql` | `audit_logs`, trigger function `private.audit()`, triggers |
| `supabase/migrations/<ts>_bootstrap.sql` | `public.create_organization(name)` for the first owner |
| `supabase/tests/database/00000-supabase_test_helpers.sql` | Vendored test helpers (pinned release) |
| `supabase/tests/database/01_fixtures.sql` | Not a test: shared fixture builder `tests.seed_two_orgs()` |
| `supabase/tests/database/10_helpers.test.sql` | Helper behaviour, revocation, search_path |
| `supabase/tests/database/20_integrity.test.sql` | Composite FKs, money checks |
| `supabase/tests/database/30_audit.test.sql` | Audit rows, append-only |
| `supabase/tests/database/90_matrix.test.sql` | Persona × table × operation matrix and cross-org attacks |
| `.github/workflows/db.yml` | CI: start stack, reset, run suite, lint |
| `supabase/README.md` | How to run, how to add a table to the matrix |

Personas used by every test (built by `tests.seed_two_orgs()`):

| Name | Is |
|---|---|
| `owner_a` | `owner` of org A |
| `manager_a` | `manager` of org A |
| `staff_a1` | `staff` of org A, scoped to property `A1` only |
| `staff_a2` | `staff` of org A, scoped to property `A2` only |
| `tenant_a` | tenant (via `tenancies.tenant_user_id`) of unit `A1-101` |
| `owner_b` | `owner` of org B (has property `B1`, unit `B1-101`, its own tenancy) |
| `nobody` | signed in, no membership, no tenancy |
| `anon` | the `anon` role |

---

### Task 1: Local Supabase stack and an empty passing suite

**Files:**
- Create: `package.json`, `supabase/config.toml` (via CLI), `supabase/tests/database/00000-supabase_test_helpers.sql`, `supabase/tests/database/05_smoke.test.sql`
- Modify: `.gitignore` (add `supabase/.temp/`, `supabase/.branches/`, `node_modules/`)

**Interfaces:**
- Produces: npm scripts `db:start`, `db:stop`, `db:reset` (`supabase db reset`), `db:test` (`supabase test db`), `db:lint` (`supabase db lint`). Test helpers `tests.create_supabase_user(name text) returns uuid`, `tests.authenticate_as(name text)`, `tests.clear_authentication()`, `tests.get_supabase_uid(name text) returns uuid`.

- [ ] **Step 1: You (the user) give your login Docker access, once.** The agent cannot do this: `sudo usermod -aG docker $USER`, then log out and in. Verify with `docker ps` (expected: an empty table, no "permission denied").
- [ ] **Step 2: Create `package.json`** with `supabase` as a pinned dev dependency (latest stable at execution time, exact version, no caret) and the five scripts. Run `pnpm install`, then `pnpm exec supabase init` (answer no to VS Code/IntelliJ settings). Set `project_id = "rentstack"` in `supabase/config.toml`.
- [ ] **Step 3: Vendor the test helpers.** Copy the install SQL of a pinned `supabase_test_helpers` release into `supabase/tests/database/00000-supabase_test_helpers.sql`; record the release tag in a comment on its first line.
- [ ] **Step 4: Write the smoke test** `05_smoke.test.sql`: `begin; select plan(2); select ok(true, 'pgTAP runs'); select isnt(tests.create_supabase_user('smoke'), null, 'can create a user'); select * from finish(); rollback;`
- [ ] **Step 5: Run it.** `pnpm db:start` then `pnpm db:test`. Expected: `Result: PASS`, 2 tests.
- [ ] **Step 6: Commit** `package.json`, `pnpm-lock.yaml`, `supabase/`, `.gitignore` with message "db: local Supabase stack and pgTAP smoke test".

---

### Task 2: Identity tables and capability presets

**Files:**
- Create: `supabase/migrations/<ts>_core_identity.sql`, `supabase/tests/database/01_fixtures.sql`, `supabase/tests/database/12_identity.test.sql`

**Interfaces:**
- Produces: enums `public.org_role` (`owner`, `manager`, `staff`) and `public.capability` (the six named above). Tables:
  - `organizations(id uuid pk default gen_random_uuid(), name text not null, created_at timestamptz not null default now())`
  - `profiles(user_id uuid pk references auth.users on delete cascade, display_name text, created_at timestamptz not null default now())`
  - `memberships(id uuid pk, org_id uuid not null references organizations, user_id uuid not null references auth.users, role org_role not null, unique (org_id, user_id), created_at)`
  - `role_capabilities(role org_role, capability capability, primary key (role, capability))` seeded in the migration: `owner` all six; `manager` all but `org.manage`; `staff` `ops.task` and `finance.write`.
- Produces: `tests.seed_two_orgs() returns void` building the personas above (users, orgs A and B, properties and units are added to it by Tasks 4 and 5; this task creates orgs, memberships and users only).

- [ ] **Step 1: Write the failing test** `12_identity.test.sql` asserting: (a) `role_capabilities` has 6 rows for `owner`, 5 for `manager`, 2 for `staff` (`results_eq` on counts); (b) the manager row set excludes `org.manage` (`is_empty`); (c) inserting a second membership for the same `(org_id, user_id)` throws `23505` (`throws_ok`); (d) with RLS on, `authenticate_as('nobody')` sees `0` rows in `organizations` and `memberships` (`is(count, 0)`).
- [ ] **Step 2: Run** `pnpm db:test`. Expected: FAIL (relation does not exist).
- [ ] **Step 3: Write the migration.** Enable RLS on all four tables. Policies at this stage: `organizations` and `memberships` select to members of the org (`user_id = auth.uid()` for own memberships); `role_capabilities` select to `authenticated`; `profiles` select/update own row. No insert/update/delete policies on `organizations` or `memberships` (writes go through `create_organization` in Task 7 and through helpers in later tasks). Revoke all from `anon`.
- [ ] **Step 4: Write `tests.seed_two_orgs()`** in `01_fixtures.sql` (a plain function file, run before tests by name order): creates the nine users, orgs A and B, and memberships for `owner_a`, `manager_a`, `staff_a1`, `staff_a2`, `owner_b`. Idempotent per transaction.
- [ ] **Step 5: Run** `pnpm db:test`. Expected: PASS.
- [ ] **Step 6: Commit** "db: organizations, memberships, capability presets".

---

### Task 3: Authorization helpers

**Files:**
- Create: `supabase/migrations/<ts>_rls_helpers.sql`, `supabase/tests/database/10_helpers.test.sql`
- Modify: `supabase/migrations/<ts>_core_identity.sql` is NOT edited; policies that need the helpers are added in later migrations.

**Interfaces:**
- Consumes: Task 2 tables.
- Produces (all `private`, `language sql stable security definer set search_path = ''`, `execute` revoked from `public` and granted to `authenticated`):
  - `private.has_org_role(p_org uuid, p_roles public.org_role[]) returns boolean`: true if `auth.uid()` has a membership in `p_org` with a role in `p_roles`.
  - `private.has_org_capability(p_org uuid, p_cap public.capability) returns boolean`: true if the caller's role in `p_org` grants `p_cap` via `role_capabilities`.
  - `private.has_property_perm(p_property uuid, p_cap public.capability) returns boolean`: true if the caller has `p_cap` in the property's org AND (role is `owner` or `manager`, or a `member_property_scopes` row links the caller to `p_property`). Reads `properties` and `member_property_scopes` (created in Task 4; this function is created in Task 4's migration, the other three here).
  - `private.is_tenant_in_org(p_org uuid) returns boolean` and `private.is_tenant_of_unit(p_unit uuid) returns boolean`: true if the caller has a `tenancies` row (`tenant_user_id = auth.uid()`, not ended) in that org or unit (created in Task 5; created in Task 5's migration).

- [ ] **Step 1: Write the failing test** `10_helpers.test.sql` using `tests.seed_two_orgs()`: as `owner_a`, `has_org_role(orgA, '{owner}')` is true and `has_org_role(orgB, '{owner}')` is false; as `manager_a`, `has_org_capability(orgA,'org.manage')` is false and `'finance.write'` true; as `staff_a1`, `'tenant.pii.read'` false; as `anon`, every helper call returns false or raises `permission denied` (use `throws_ok` with `42501` for the denied case).
- [ ] **Step 2: Add the metadata assertions** to the same file: for each helper, `pg_proc.provolatile = 's'`, `prosecdef = true`, and `proconfig` contains `search_path=`.
- [ ] **Step 3: Add the revocation test** (Review Focus 2): as `owner_a` in one transaction, `has_org_role(orgA,'{staff}')` checked as `staff_a1` is true; reset authentication, delete `staff_a1`'s membership as superuser, re-authenticate as `staff_a1`: now false, same session.
- [ ] **Step 4: Run.** Expected: FAIL.
- [ ] **Step 5: Implement** `has_org_role` and `has_org_capability` in `<ts>_rls_helpers.sql`.
- [ ] **Step 6: Run.** Expected: PASS for the parts that do not need properties or tenancies; the other helpers' tests are added in Tasks 4 and 5.
- [ ] **Step 7: Commit** "db: authorization helpers".

---

### Task 4: Properties, units and staff scopes

**Files:**
- Create: `supabase/migrations/<ts>_property.sql`, `supabase/tests/database/20_integrity.test.sql`

**Interfaces:**
- Consumes: `private.has_org_capability`, `tests.seed_two_orgs()`.
- Produces: tables
  - `properties(id uuid pk, org_id uuid not null references organizations, name text not null, area text not null, created_at, unique (id, org_id))` (Phase 0's `Building`).
  - `units(id uuid pk, org_id uuid not null, property_id uuid not null, code text not null, floor int not null, default_rent bigint not null check (default_rent >= 0), currency text not null default 'BDT' check (currency='BDT'), occupancy text not null check (occupancy in ('occupied','vacant','notice_given','under_repair')), foreign key (property_id, org_id) references properties (id, org_id), unique (property_id, code))`.
  - `member_property_scopes(user_id uuid, property_id uuid, org_id uuid, primary key (user_id, property_id), foreign key (property_id, org_id) references properties (id, org_id))` with an index on `(user_id, property_id)`.
  - Function `private.has_property_perm(p_property uuid, p_cap public.capability) returns boolean`, as specified in Task 3.
  - `tests.seed_two_orgs()` extended: properties `A1`, `A2` (org A), `B1` (org B); units `A1-101`, `A1-102`, `A2-101`, `B1-101`; scopes `staff_a1`→`A1`, `staff_a2`→`A2`.
- Policies: `properties` select to `has_property_perm(id,'ops.task')` OR `has_property_perm(id,'finance.read')` OR `is_tenant_of_property` (added in Task 5); insert/update/delete require `has_property_perm(id,'property.write')` / `has_org_capability(org_id,'property.write')` for insert; `units` same shape via `property_id`; `member_property_scopes` select own rows or `org.manage`; writes `org.manage` only.

- [ ] **Step 1: Write the failing integrity test** `20_integrity.test.sql`: (a) inserting a unit with `org_id` = org A but `property_id` = `B1` throws `23503` (Review Focus 1); (b) negative `default_rent` throws `23514`; (c) `currency = 'USD'` throws `23514`; (d) as `staff_a1`, `select count(*) from properties` is 1 and from `units` is 2; as `staff_a2` the counts are 1 and 1; (e) as `manager_a` the counts are 2 and 3; (f) as `nobody` 0 and 0 (Review Focus 3).
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Write the migration** as specified, with RLS enabled, `anon` revoked, and `has_property_perm`.
- [ ] **Step 4: Extend `tests.seed_two_orgs()`** as specified.
- [ ] **Step 5: Add to `10_helpers.test.sql`** the `has_property_perm` assertions: `staff_a1` true for `A1` + `ops.task`, false for `A2`, false for `A1` + `property.write`; `manager_a` true for both properties + `property.write`.
- [ ] **Step 6: Run.** Expected: PASS.
- [ ] **Step 7: Commit** "db: properties, units, staff scopes".

---

### Task 5: Tenancies, the staff directory view, and tenant access

**Files:**
- Create: `supabase/migrations/<ts>_tenancies.sql`
- Modify: `supabase/tests/database/20_integrity.test.sql`, `10_helpers.test.sql`

**Interfaces:**
- Consumes: `units`, `private.has_org_capability`, `private.has_property_perm`.
- Produces: `tenancies(id uuid pk, org_id uuid not null, unit_id uuid not null, tenant_user_id uuid null references auth.users, tenant_name text not null, phone text null check (phone ~ '^\+[1-9][0-9]{7,14}$'), rent bigint not null check (rent >= 0), service_charge bigint not null default 0 check (service_charge >= 0), currency text default 'BDT' check, due_day smallint not null default 5 check (due_day between 1 and 28), started_on date not null, ended_on date null, foreign key (unit_id, org_id) references units (id, org_id))` (requires `unique (id, org_id)` on `units`, added in this migration). View `public.tenancy_directory (id, org_id, unit_id, tenant_name)` with `security_invoker = false` and its own filter: rows where the caller has `ops.task` or `finance.write` on the unit's property. Functions `private.is_tenant_in_org(uuid)`, `private.is_tenant_of_unit(uuid)`, `private.is_tenant_of_property(uuid)`.
- Policies on `tenancies`: select if `has_org_capability(org_id,'tenant.pii.read')` (owner, manager) OR `tenant_user_id = auth.uid()`; insert/update/delete `has_org_capability(org_id,'property.write')`. Tenant additionally gets select on their own `units` and `properties` row (add `is_tenant_of_unit` and `is_tenant_of_property` to those policies).
- `tests.seed_two_orgs()` extended: tenancy in `A1-101` for `tenant_a` (phone and rent set) and one in `B1-101`.

- [ ] **Step 1: Write the failing tests** (in `20_integrity.test.sql`): (a) `tenant_a` sees exactly 1 `tenancies` row, their own; and exactly 1 `units` and 1 `properties` row; (b) `staff_a1` reads 0 rows from `tenancies` but 1 row from `tenancy_directory`, and `select phone from tenancy_directory` throws `42703`; (c) `owner_a` and `manager_a` read both org A tenancies; (d) `owner_a` reads 0 rows of org B's tenancy by `where id = <B's id>` (Review Focus 1, attack by filter); (e) `phone = '017...'` (not E.164) throws `23514`; (f) `due_day = 29` throws `23514`; (g) Review Focus 4: make `staff_a1` also a tenant of an org B unit; as that user, `tenancies` shows only org B's row and `properties` shows `A1` (staff scope) and the org B property of the tenancy, never `A2`.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Write the migration.**
- [ ] **Step 4: Extend the fixtures and the `10_helpers` file** with `is_tenant_of_unit` assertions: true for `tenant_a` on `A1-101`, false on `A1-102`, false for `owner_a`.
- [ ] **Step 5: Run.** Expected: PASS.
- [ ] **Step 6: Commit** "db: tenancies, staff directory view, tenant access".

---

### Task 6: Append-only audit log

**Files:**
- Create: `supabase/migrations/<ts>_audit.sql`, `supabase/tests/database/30_audit.test.sql`

**Interfaces:**
- Consumes: all tables above.
- Produces: `audit_logs(id bigint generated always as identity pk, at timestamptz not null default now(), actor uuid null, org_id uuid null, table_name text not null, row_id uuid null, action text not null check (action in ('insert','update','delete')), old_row jsonb, new_row jsonb)`; trigger function `private.audit() returns trigger` (`security definer`, `set search_path = ''`, reads `auth.uid()` which is null for service role and migrations); `after insert or update or delete ... for each row` triggers on `organizations`, `memberships`, `member_property_scopes`, `properties`, `units`, `tenancies`. Policies: select for `has_org_capability(org_id,'org.manage')` only. `revoke update, delete, truncate on audit_logs from anon, authenticated, service_role`.

- [ ] **Step 1: Write the failing test** `30_audit.test.sql`: (a) as `owner_a`, updating a unit's `default_rent` adds exactly one `audit_logs` row with `action='update'`, `actor = owner_a`'s id, and `old_row->>'default_rent'` / `new_row->>'default_rent'` matching; (b) a single `update units set floor = floor + 0 where property_id = A1` touching 2 rows adds exactly 2 audit rows (Review Focus 5); (c) the same update run as superuser with no signed-in user succeeds and records `actor is null`; (d) `owner_a` can read the org's audit rows but `staff_a1` and `tenant_a` read 0; (e) `owner_a` running `update audit_logs ...` or `delete from audit_logs` throws `42501`; (f) `owner_b` reads none of org A's audit rows.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Write the migration.**
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit** "db: append-only audit log".

---

### Task 7: First-owner bootstrap

**Files:**
- Create: `supabase/migrations/<ts>_bootstrap.sql`
- Modify: `supabase/tests/database/12_identity.test.sql`

**Interfaces:**
- Produces: `public.create_organization(p_name text) returns uuid`, `language plpgsql security definer set search_path = ''`, callable by `authenticated` only; inserts the organization and an `owner` membership for `auth.uid()` in one transaction; raises `28000` if `auth.uid()` is null and `22023` if the trimmed name is empty. Also a trigger `on auth.users` insert creating the caller's `profiles` row.

- [ ] **Step 1: Write the failing test:** as `nobody`, `create_organization('  Green Villa ')` returns a uuid; afterwards `nobody` is `owner` of it (`has_org_role` true), the stored name is `'Green Villa'`, and an audit row exists; empty name throws `22023`; as `anon` it throws `42501`; a new auth user has a `profiles` row.
- [ ] **Step 2: Run.** Expected: FAIL.
- [ ] **Step 3: Implement** the function and the profile trigger.
- [ ] **Step 4: Run.** Expected: PASS.
- [ ] **Step 5: Commit** "db: create_organization and profiles trigger".

---

### Task 8: The role matrix and cross-org attacks

**Files:**
- Create: `supabase/tests/database/90_matrix.test.sql`

**Interfaces:**
- Consumes: every table and persona above.
- Produces: one expectations table inside the test, `values (persona, table, op, expected)` for the 8 personas × these tables: `organizations, profiles, memberships, role_capabilities, properties, units, member_property_scopes, tenancies, tenancy_directory, audit_logs` × `select, insert, update, delete`, with `expected` one of `allow`, `deny`, `own` (allowed only on the persona's own rows). A single loop runs each case in a savepoint and asserts the outcome with `ok(...)`. `plan()` is computed from the table so a new row cannot be silently skipped.

- [ ] **Step 1: Write the matrix** with the expectations from the capability presets: `owner_a` allow everywhere in org A except `audit_logs` update/delete and `memberships` insert for another org; `manager_a` no `org.manage` writes (memberships, scopes) but all `property.write` and `tenant.pii.read` operations; `staff_a1` select on scoped `properties`/`units`, select on `tenancy_directory`, nothing else; `tenant_a` `own` select on `tenancies`, `units`, `properties`, nothing writable; `nobody` and `anon` deny everywhere; `owner_b` allow only on org B's rows.
- [ ] **Step 2: Add cross-org attacks** (each with `throws_ok` or `is_empty`): (a) `owner_a` inserts a unit with `org_id` of org B and a property of org B → denied; (b) `owner_a` updates one of their units setting `org_id` to org B → denied by `with check`; (c) `owner_a` selects `from units where org_id = <B's org id>` → empty; (d) `owner_a` inserts a membership for themselves in org B → denied; (e) `staff_a1` selects `from units where property_id = <A2>` → empty; (f) `tenant_a` inserts a tenancy for themselves → denied; (g) `owner_b` `select * from audit_logs where org_id = <A>` → empty.
- [ ] **Step 3: Run.** Expected: PASS with every case green. A failing case means a missing or too-wide policy: fix the policy in its own migration, not the expectation.
- [ ] **Step 4: Add a guard test** that fails if any table in `public` is missing from the matrix: compare `pg_tables where schemaname='public'` with the distinct table names in the expectations.
- [ ] **Step 5: Commit** "db: role matrix and cross-org attack tests".

---

### Task 9: CI and docs

**Files:**
- Create: `.github/workflows/db.yml`, `supabase/README.md`
- Modify: `CLAUDE.md` (Verify block), `docs/superpowers/plans/2026-12-09-rentstack-ui-demo.md` (Status), `README.md`

- [ ] **Step 1: Write `.github/workflows/db.yml`**: on pull requests and pushes to `main`, paths `supabase/**` and `package.json`; steps: checkout, `pnpm/action-setup`, `pnpm install --frozen-lockfile`, `pnpm db:start`, `pnpm db:reset`, `pnpm db:test`, `pnpm db:lint`. Expected on GitHub: green.
- [ ] **Step 2: Write `supabase/README.md`**: how to run (Docker group), how the personas work, and the rule "a new table is not done until it has a row in `90_matrix.test.sql`".
- [ ] **Step 3: Update `CLAUDE.md`'s Verify block** with `pnpm db:reset && pnpm db:test`; update the roadmap Status to "Phase 1 complete" with the test count; add one line to `README.md`.
- [ ] **Step 4: Full run from empty:** `pnpm db:reset && pnpm db:test && pnpm db:lint`. Expected: all green, no warnings about `anon` privileges or missing RLS.
- [ ] **Step 5: Push a branch and confirm the workflow is green** (requires your go-ahead to push; the agent asks first).
- [ ] **Step 6: Commit** "ci: database checks; docs for phase 1".

---

## Self-review

- **Spec coverage:** schema (Tasks 2, 4, 5), RLS helpers with fixed `search_path` and indexed scopes (3, 4), capabilities as presets (2), no JWT scopes (3 revocation test), audit triggers and revoked UPDATE/DELETE (6), pgTAP role × table × operation matrix with cross-org IDs in bodies and filters (8), CI on each migration (9). Ledger, claims, bills and the public projection are intentionally later phases (3, 5, and v2).
- **Decisions the spec left open:** tenants are reached through `tenancies.tenant_user_id`, not memberships; staff see a name-only directory, not phone numbers or rent; `tenancies` lands in Phase 1 so tenant and staff isolation can be tested now.
- **Not in this phase:** hosted Supabase project and region choice (Mumbai or Singapore, benchmarked from Dhaka) at the start of Phase 2; Flutter `supabase_flutter` wiring (Phase 2).
- **Types and names** are the same across tasks: personas, `tests.seed_two_orgs()`, `private.has_org_role`, `has_org_capability`, `has_property_perm`, `is_tenant_of_unit`, `is_tenant_of_property`, `is_tenant_in_org`.

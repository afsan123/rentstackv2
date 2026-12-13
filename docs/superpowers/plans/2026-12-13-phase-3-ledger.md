# Phase 3: tenancy and ledger

Status: built, 13 December 2026, on `feat/phase-3-ledger`.

**Goal:** double-entry books per tenancy, matching the demo's money rules, so
Phases 4 and 5 post bills and payments into them.

## What was built

- Migration `20261213000100_ledger.sql`: `journal_entries`, `journal_lines`,
  the `tenancy_balances` view, and `post_charges`, `post_adjustment`,
  `post_payment`.
- Accounts: receivable, advance, income (rent, service, adjustment), received.
- Tests: `22_ledger.test.sql` (money rules and who may post), new rows in
  `90_matrix.test.sql`.
- App: `SupabasePropertyRepository` reads each tenancy's advance from
  `tenancy_balances`; the live test posts a charge and an overpayment.

## Decisions

- **Charge templates:** the tenancy's `rent` and `service_charge` are the
  template. A separate table adds nothing until there are extra recurring
  charges (gas, parking); add one then.
- **The ledger is per tenancy, not per bill.** Bills arrive in Phase 4 and will
  reference a charge entry. A credit on receivable moves to advance at once, and
  an advance is applied to what is owed at once, as the demo does.
- **Who posts:** owners and managers (`finance.read` and `finance.write`).
  Caretakers hold `finance.write` for recording cash but cannot post: cash
  becomes money in the books only when the owner confirms it.
- **Safe to repeat:** one charge per tenancy per month; a payment `ref` (the
  claim id) posts once.
- **Append-only:** no privileges, a trigger that refuses edits, and
  `on delete restrict` so a tenancy with entries cannot be deleted. A property
  or unit with such a tenancy cannot be deleted either.
- A charge copies the rent as it is at posting time; later rent changes do not
  alter past charges.

## Not done

- Reversing a wrong payment (Phase 5, with claim rejection after confirmation).
- A reconciliation or collection report (Phase 6).
- Deleting a building that has ever had a tenant: refused for now; archiving is
  a later decision.

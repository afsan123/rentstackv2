# UI/UX guidelines

These rules turn the tokens and components into screens. They apply to the Flutter app first and to the tenant web pages second.

## Navigation by role

Each role sees its own bottom navigation, never a shared menu with items hidden. A person with two roles switches context from the profile sheet; the app bar shows the active context in `caption`.

| Role | Bottom navigation (max 4) | Home answers |
| --- | --- | --- |
| Owner / manager | Home · Units · Money · More | "Who hasn't paid this month, and what needs my confirmation?" |
| Staff (caretaker) | Today · Issues · Record · More | "What do I need to do in this building today?" |
| Tenant (app) | Home · Bills · Issues · More | "What do I owe and is my issue being fixed?" |
| Tenant (web link) | No navigation; one page per link | "What is this bill and how do I pay it?" |

- Selected tab: `evergreen` icon and label on an `evergreen-soft` pill. Unselected: `ink-muted`.
- Never more than four tabs. Settings, help and profile live in More.
- Deep links from SMS open the exact bill, receipt or issue, never the home screen.

## Screen templates

**Owner home**
1. App bar: building selector ("All buildings" or one name) and the period ("December 2026").
2. Hero: collected vs billed as `AmountText` in `amount-hero`, a single progress bar, and "updated 2 min ago" in `caption`.
3. "Needs you": claims waiting to confirm, as `ConfirmRow`s. Hidden when empty.
4. Unpaid units: list of `BillCard`s, overdue first, then due.
5. One sticky primary action when relevant ("Send December bills"), otherwise none.

**Building / units**
- `UnitGrid` first: floors as rows top to bottom, highest floor at the top, as the building stands.
- Tile shows unit code and a status word. Tapping opens the unit sheet, not a new page.
- A toggle switches the grid between Occupancy and Payment views.

**Staff today**
- Three large tiles (Record cash · Report issue · Visitor) above a task list.
- Every form fits one screen on a 360 × 640 phone at 130% text size.

**Tenant bill (web link)**
- Order: amount and due date → line items → how to pay (owner's channels with copy buttons) → "I've paid" claim button → receipts.
- No sign-in to view a bill. The link is signed and expires; a claim asks only for TrxID and amount.

## Forms

- One column, labels above inputs, `label` style. Required by default; mark the few optional fields "(optional)", never asterisks.
- Use the right keyboard: phone pad for phone and TrxID, numeric for amounts, text only where needed.
- Prefill everything the system knows: amount due, today's date, the tenant's usual channel.
- Validate on blur, not per keystroke. Errors appear under the field in `overdue` with an icon and say how to fix it: "TrxID has 10 characters. You entered 8."
- Long forms (building setup, listing) save drafts automatically and show "Draft saved".
- Destructive actions use a confirmation sheet that names the object: "Remove unit 4B? Its bill history stays."

## Lists and data

- Rows are at least 64px tall with the amount right-aligned in tabular figures.
- Sort by what needs action: overdue, then due, then paid.
- Tables collapse to stacked rows on phones; never side-scroll money.
- Every money list shows its period and freshness above it.
- Group by floor or by month, with sticky group headers in `label`.

## States

| State | Pattern | Example copy |
| --- | --- | --- |
| Empty, first use | Short sentence + one action | "No units yet. Add floors and units to start billing." |
| Empty, all clear | Calm confirmation, no action | "Everyone has paid for December." |
| Loading | Skeleton rows on `surface-sunken`; keep the app bar live | — |
| Offline | `SyncBanner` in `info`; actions still allowed and queued | "Offline · 3 actions will sync" |
| Sync failed | `SyncBanner` in `overdue` with Retry | "2 actions didn't sync. Retry" |
| Error | Inline where it happened, with a fix; never a blank page | "Couldn't load bills. Pull down to try again." |
| No permission | Say who can grant it | "Only the owner can change payment details." |

## Money-specific patterns

- **Billing run:** always a preview first ("12 bills · ৳ 3,42,000 · send on 2 Jan"), one tap to send, a summary after ("Sent to 11. 1 tenant has no phone. Add now").
- **Payment claim:** the tenant sees "Waiting for owner" (`due`) until confirmed; overdue reminders stop when a claim is submitted.
- **Confirmation:** owner sees claim amount, TrxID, channel and time side by side with the bill; Confirm is the `action` button, "Doesn't match" is quiet.
- **Corrections:** never edit a posted bill. Offer "Add adjustment" and show both lines.
- **Receipts:** show receipt number, payment date, channel, TrxID and remaining balance. A receipt is never shown before the payment is confirmed.

## Notifications

- Push and SMS bodies never show amounts or names on the lock screen by default: "You have a new bill from your building."
- One SMS per event; a monthly tenant gets at most bill, one reminder and a receipt.
- Notification taps deep-link to the exact item.
- Quiet hours 10pm–8am Asia/Dhaka for reminders.

## Accessibility checklist

- [ ] Text contrast 4.5:1 or more (3:1 at 24px+) in light and dark; every pair is noted in `tokens.json`.
- [ ] Touch targets 48 × 48 dp or larger, 8dp apart.
- [ ] Works at 200% system text size in Bangla without clipped or overlapping text.
- [ ] Every icon-only button has a label for TalkBack in both languages.
- [ ] Status never relies on colour: word plus icon on every chip and tile.
- [ ] Focus order follows reading order; focus ring visible on every control.
- [ ] Amounts are read with currency: "1 lakh 25 thousand taka", not "one two five zero zero zero".

## Do and don't

| Do | Don't |
| --- | --- |
| Show the amount owed before any other text | Open with a greeting or a chart |
| Use one `action` button per screen | Colour secondary buttons with `action` |
| Write "Overdue · 12 days" | Show a red dot with no word |
| Queue staff actions offline and say so | Block the caretaker with a spinner |
| Let tenants pay their usual way and submit a claim | Force app install to see a bill |
| Keep tenant data off public and lock screens | Put names or amounts in push previews |

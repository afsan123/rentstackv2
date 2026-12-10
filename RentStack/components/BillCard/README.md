# BillCard

One tenancy's bill for one period: unit, tenant, period, status and the amount still owed, tappable to open the bill.

**Consumer provides:** `unit`, optional `tenant` (hidden on public or shared screens), `period` (what the bill covers), `amount` (poisha still owed, or the total when paid), `status`, optional `statusDetail`, optional `lang` and `digits`. Wrap it in a button or link for navigation.

- Lists of bills sort overdue first, then due and partly paid, then waiting, then paid.
- The amount is right-aligned in `title` size so a column of cards scans like a ledger.
- The same layout is used in the app, the tenant web page and the PDF bill.

Don't: show phone numbers on the card, or show more than one amount (put line items in the bill detail).

# ConfirmRow

An owner's one-tap check of a tenant's payment claim against their own bKash, Nagad, bank or cash record.

**Consumer provides:** `unit`, `tenant`, `channel`, `trxId`, `time`, `amount` (claimed, poisha), optional `billAmount` (to warn about partial payments), and handlers for Confirm and Doesn't match.

- Show everything the owner needs to find the transaction in their own statement: channel, TrxID, time and amount.
- When the claim is less than the bill, say what will remain due before they confirm.
- Confirm is the screen's `primary`; "Doesn't match" is quiet and asks for a short reason the tenant will see.
- After confirming, the row collapses with "Receipt sent" and an Undo for 10 seconds.

Don't: auto-confirm claims, or hide the TrxID behind a tap.

# ClaimSheet

The tenant's "I've paid" bottom sheet: channel, transaction ID and amount, sent to the owner to confirm.

**Consumer provides:** `amount` (prefilled from the bill, poisha), `channels` (from the owner's configured payment details), `selected`, optional `trxId`, an optional screenshot picker, and a submit handler.

- Opens from the bill page and the tenant app; works without sign-in from a signed bill link.
- Prefill the amount due; the tenant edits it only for partial payments.
- For Cash, replace the TrxID field with "Paid to" (caretaker or owner name).
- After submit, the bill shows "Waiting for owner" and reminders stop.

Don't: call this a payment or show a receipt; nothing has been confirmed yet.

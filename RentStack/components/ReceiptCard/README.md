# ReceiptCard

Proof of a confirmed payment, shown in the app, on the tenant's receipt link and printed in the PDF.

**Consumer provides:** `unit`, `building`, `amount` (poisha), `number` (unique receipt number), `paidOn`, `channel`, `trxId`, `remaining` (balance after this payment, poisha; negative = advance).

- A receipt exists only after the owner confirms or a provider verifies the payment.
- Always show the remaining balance, even when it is zero.
- Receipt numbers never change; corrections create a new adjustment, not a new receipt for the same money.

Don't: show a receipt for a pending claim, or omit the receipt number.

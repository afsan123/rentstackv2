# Button

A button starts one action; exactly one `primary` button per screen, for the thing the screen is for.

**Consumer provides:** `children` (verb-first label, 2–3 words), `onClick`, optional `variant` (`primary` | `quiet` | `text` | `danger`), `block` for full width, `disabled`, plus any native button props.

- `primary` uses `action` with `on-action`: Send bills, Confirm payment, Submit claim.
- `quiet` is the default for everything else.
- `text` for low-weight actions inside cards and banners (Retry, Edit charges).
- `danger` only inside a confirmation sheet that names the object being removed.
- Height is 48px minimum. On phones, the screen's primary button sits in a sticky bar at the bottom, `block`.
- A disabled button needs a visible reason next to it ("Add a phone number to send this bill").

Don't: two primary buttons on one screen, "OK" or "Submit" alone, icons without labels.

# PhoneField

A Bangladesh mobile number input with a fixed +880 prefix that accepts 01XXXXXXXXX or 1XXXXXXXXX and stores E.164.

**Consumer provides:** `id`, optional `label`, `value`, optional `help`, optional `error` (a sentence that says how to fix it), and change handling that normalises to `+8801XXXXXXXXX`.

- Opens the numeric keypad; accepts Bangla digits and strips spaces and dashes.
- Validates on blur, never per keystroke.
- Does not reveal whether a number already has an account.

Don't: assume one carrier's prefix, or ask for the number twice.

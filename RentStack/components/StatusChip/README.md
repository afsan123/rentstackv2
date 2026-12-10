# StatusChip

A chip states one status in a word plus an icon, coloured by tone; it is the only way statuses appear.

**Consumer provides:** `status` (`paid` | `confirmed` | `due` | `partial` | `waiting` | `overdue` | `notmatched` | `vacant` | `info`), optional `lang` (`en` | `bn`), optional `detail` (a short qualifier such as "12 days" or a date), optional `children` to override the label.

- Tones: `paid` green, `due` amber (due, partly paid, waiting), `overdue` red (overdue, not matched), `info` blue, neutral for vacant.
- The word carries the meaning; colour and icon only reinforce it. Never render a coloured dot alone.
- Keep `detail` under 12 characters; long Bangla labels wrap the row, not the chip.

Don't: invent new statuses per screen, use chips as buttons, or colour a chip without a status behind it.

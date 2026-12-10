# AmountText

Renders a BDT amount from integer poisha with ৳, lakh grouping and tabular figures, the only way money appears in the UI.

**Consumer provides:** `value` (integer poisha; 12500000 = ৳ 1,25,000), optional `size` (`hero` | `title` | `body`), optional `digits` (`latin` default, or `bangla`), optional `lang` for the advance label.

- Lakh grouping always: ৳ 1,25,000, never ৳ 125,000.
- Zero poisha are hidden; non-zero poisha show two places (৳ 22,500.50).
- A negative balance renders as "Advance ৳ 5,000" in `paid`, never with a minus sign.
- `hero` once per screen, for the number the screen is about.
- Use `formatTaka(poisha, digits)` from the same bundle in non-React code so PDFs and SMS match.

Don't: pass floating-point taka, round silently, or mix digit systems in one screen.

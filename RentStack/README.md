RentStack is a Bangladesh-first building operations app for owners, caretakers and tenants. The interface should feel like a well-kept ledger: calm, exact and in plain Bangla or English. Every screen answers one question about money, units or work, and the next action is always obvious.

## Principles

1. **Money reads at a glance.** Amounts are the largest text on any screen that shows them, set in `amount-hero` or `title`, always with ৳ and lakh grouping. A person should know what is owed before reading a sentence.
2. **One primary action per screen.** Exactly one `action` button, in the thumb zone. Everything else is a quiet button, a text link or a row tap.
3. **Status is a word first.** Every state carries a word and an icon; colour only reinforces it. A colour-blind owner on a cracked screen in sunlight must still see what is overdue.
4. **Bangla is the default, not a translation.** Staff and tenant surfaces open in Bangla. Layouts are designed in Bangla first, because it runs longer and taller than English.
5. **Never block on the network.** Staff actions queue offline and say so. Money confirmations are the one thing that wait for the server, and the UI says that too.
6. **Private by default.** Show the minimum personal data each role needs. No tenant names, phone numbers or amounts on lock screens, public pages or shared screenshots.

## Content fundamentals

- **Voice:** plain, polite, specific. Speak like a trustworthy building manager, not a bank or a startup. No exclamation marks, no emoji, no slang.
- **Person:** address the user as "you" (Bangla আপনি, never তুমি). The app refers to itself rarely and never as "we" in errors.
- **Casing:** sentence case everywhere in English: "Send bills", "Record cash". Product nouns stay lowercase: bill, receipt, claim, unit.
- **Verbs on buttons:** verb first, two or three words: "Confirm payment", "Submit claim", "Add unit". Never "OK", "Yes" or "Submit" alone.
- **Numbers:** ৳ 1,25,000 with lakh grouping in both locales. Bangla locale may use Bangla digits (৳ ১,২৫,০০০) per user setting. Zero poisha are hidden; non-zero poisha show two places.
- **Dates:** "5 Jan 2027" in English, "৫ জানুয়ারি ২০২৭" in Bangla. Relative time only under 24 hours ("2 min ago"). Always Asia/Dhaka.
- **Real examples:**
  - Bill line: "December rent · Due 5 Jan" / "ডিসেম্বরের ভাড়া · শেষ তারিখ ৫ জানুয়ারি"
  - Success: "Payment confirmed. Receipt sent to Rahman." / "পেমেন্ট নিশ্চিত হয়েছে। রহমানকে রসিদ পাঠানো হয়েছে।"
  - Error: "Couldn't send. You're offline. We'll retry when you're back." is wrong (uses "we"). Write: "Not sent yet. It will go when you're back online."

The full writing and localisation rules are in the Writing and localisation section.

## Visual foundations

**Colour.** `paper` is the ground, `surface` holds content, `line` separates. `evergreen` is structure (app bar, selected navigation, links). `action` is reserved for the single primary button. Status uses four pairs, each a strong colour on its `*-soft` fill: `paid`, `due`, `overdue`, `info`. Status colours never decorate and never appear without a word. Dark theme is a full peer, not an inversion: use the token, never a hex.

**Type.** One stack, `sans`: Noto Sans Bengali for Bangla glyphs, Inter for Latin and figures, chosen per character by unicode range, so mixed lines like "ইউনিট 4B" render correctly. English styles are the `English` group; Bangla screens use the `Bangla` group (`bn-*`), which runs 1–2px larger and noticeably taller to keep matras and conjuncts from clipping. All amount columns use tabular figures (`font-variant-numeric: tabular-nums`). Never letter-space Bangla. Never set Bangla below 13px.

**Spacing and layout.** 4px base, tokens `space-1` to `space-7`. Phone screens use `space-4` side margins and `space-5` between cards. Every tappable element is at least 48px tall (`space-7`) even when it looks smaller. Content is a single column on phones; tables become stacked rows.

**Shape.** `radius-md` for buttons, inputs and cards; `radius-sm` for chips and unit tiles; `radius-lg` for the top of bottom sheets; `radius-pill` only for status chips and the selected nav pill.

**Elevation.** Flat. Cards are `surface` with a 1px `line` border. `shadow-sheet` is used only for bottom sheets and the sticky action bar. No gradients, no glass, no decorative illustrations on working screens.

**Focus and states.** Focus: 2px solid `focus-ring`, 2px offset, on every focusable element. Pressed: darken by overlaying `ink` at 8%. Disabled: 40% opacity plus a reason in helper text, never a silent grey button. Loading: skeleton rows on `surface-sunken`, never a full-screen spinner for lists.

**Motion.** 150–200ms ease-out for sheets and expanding rows. No motion that carries meaning on its own; respect the system reduce-motion setting.

## Iconography

- No RentStack logo exists yet. Set the name in `sans` 600 weight in `evergreen`; do not draw a mark.
- Use Material Symbols Rounded, outlined, 24px, weight 400, in `ink` or the status colour. It ships with Flutter and covers the needed glyphs. This is a recommendation, not an existing brand asset.
- Fixed status icons: paid = check_circle, due = schedule, overdue = error, waiting/claimed = hourglass_top, not matched = cancel, info = info, offline queued = cloud_upload.
- Payment channel marks (bKash, Nagad, Rocket, banks) are the providers' own trademarks. Use them only as supplied by each provider under its brand rules; until then show the channel name as text.

## Using this system in code

- Flutter: mirror `tokens.json` into a `ThemeExtension` (`RsColors`, `RsSpacing`, `RsRadius`) with light and dark instances, and two `TextTheme`s (English, Bangla) switched by locale.
- Web pages (tenant bill links, receipts): load `tokens.css` and `components/bundle.css`; components are in `components/bundle.js` as `window.RentStack` and need React 18.
- Receipts and PDFs use the same tokens and the same `BillCard` and `ReceiptCard` layout so print matches screen.

# Writing and localisation

Write every string in Bangla and English together, design the layout with the Bangla string, and keep both equally short and polite.

## Rules

- Every user-facing string has a key and both translations before merge. No hard-coded text.
- Design and test layouts with the Bangla string; it is usually longer and taller.
- Use আপনি and polite verb forms in Bangla. Avoid English loanwords where a common Bangla word exists (বিল, রসিদ, ভাড়া are fine and familiar).
- Keep RentStack, bKash, Nagad, Rocket and TrxID in Latin script inside Bangla sentences.
- Amounts: ৳ prefix with a space, lakh grouping (৳ 1,25,000). Bangla digits only when the user picks them.
- Search and inputs accept Bangla and Latin digits and normalise them.
- Phone numbers display as 01XXX-XXXXXX and are stored as +8801XXXXXXXXX.
- Dates use Gregorian months in both languages; show the year only when it is not the current year.

## Vocabulary

| Concept | English (UI) | Bangla (UI) | Notes |
| --- | --- | --- | --- |
| Bill | Bill | বিল | One month's charges for a tenancy |
| Rent | Rent | ভাড়া | |
| Service charge | Service charge | সার্ভিস চার্জ | Commonly said in English form |
| Advance | Advance | অগ্রিম | Money held and adjusted against bills |
| Due | Due | পরিশোধযোগ্য | Not yet late |
| Overdue | Overdue | বকেয়া | Past due date |
| Partly paid | Partly paid | আংশিক পরিশোধিত | |
| Paid | Paid | পরিশোধিত | |
| Payment claim | Payment claim | পেমেন্টের তথ্য | Tenant's "I've paid" submission |
| Waiting for owner | Waiting for owner | মালিকের নিশ্চিতকরণের অপেক্ষায় | Claim submitted, not confirmed |
| Not matched | Not matched | মেলেনি | Claim rejected |
| Receipt | Receipt | রসিদ | Only after confirmation |
| Unit | Unit | ইউনিট | Flat, shop or office |
| Vacant | Vacant | খালি | |
| Caretaker | Caretaker | কেয়ারটেকার | |
| Issue | Issue | সমস্যা | Maintenance request |

These Bangla terms are working choices; confirm them with owners and tenants in pilot interviews before release.

## SMS templates

Keep each under one SMS part where possible; Bangla SMS uses Unicode, so it holds fewer characters than English.

- Bill: "RentStack: December bill for unit 4B is ready. View and pay: rs.link/b/X7K2"
- Bangla bill: "RentStack: ইউনিট ৪বি-এর ডিসেম্বরের বিল তৈরি। দেখুন: rs.link/b/X7K2"
- Reminder: "RentStack: Your bill for unit 4B is due on 5 Jan. rs.link/b/X7K2"
- Receipt: "RentStack: Payment received for unit 4B. Receipt: rs.link/r/9QD1"

Short links are signed and expire. Never put amounts or full names in SMS text.

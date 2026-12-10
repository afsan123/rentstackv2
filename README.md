# RentStack

Building operations for owners, caretakers and tenants in Bangladesh.

This is the **UI demo**: every MVP screen on in-memory demo data. Nothing is
sent anywhere, and closing the app resets it.

| Folder | What it is |
| --- | --- |
| `app/` | Flutter app: owner, caretaker and tenant |
| `web/` | Next.js tenant bill and receipt pages (the SMS link) |
| `RentStack/` | Design system (source of the tokens) |
| `docs/superpowers/plans/` | Development plan and roadmap |

## Run it

```bash
cd app && flutter run
```

```bash
cd web && pnpm install && pnpm dev
```

Web demo links: `/b/demo` (bill) and `/r/demo-paid` (receipt).

## Test it

```bash
cd app && flutter analyze && flutter test
```

```bash
cd app && flutter test integration_test -d linux
```

```bash
cd web && pnpm test && pnpm build
```

## Signing in

Any valid mobile number and any six digits. Then pick a role.
Caretaker PIN: `1234`. **More → Switch role** changes who you are, and
**More → Reset demo data** starts over.

## Five-minute demo for owner interviews

1. **Owner → Home.** "Who hasn't paid?" Two overdue units, two payments waiting.
2. Tap **Confirm payment** on one. Point out Undo, and that the receipt only
   exists after the owner confirms.
3. Tap **Send December 2026 bills → Send bills.** One tenant has no phone and is
   named, with **Add now**.
4. **Switch role → Tenant.** The tenant sees what they owe and your bKash number.
   Tap **I've paid**, enter any TrxID.
5. **Switch role → Owner.** The claim is waiting. Confirm it, then show the
   receipt as the tenant.
6. Ask: *How do you do this today? What would you pay for it?*

## Timed caretaker tasks (target: under 30 seconds each)

| Task | Start at | Done when |
| --- | --- | --- |
| Record ৳ 18,500 cash from unit 1B | Today | "Sent to the owner to confirm" appears |
| Report a water leak with a photo | Today | "Issue reported" appears |
| Mark the stair light issue as assigned | Issues | The chip reads "Assigned" |

Write down the time and where they hesitated.

## Not real yet

Sign-in, SMS, the camera, the offline queue (simulated by **More → Simulate
offline**) and PDF receipts arrive with the backend phases in the plan.

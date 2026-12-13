const en = {
  bill: 'Bill', receipt: 'Receipt', unit: 'Unit', due: 'Due', youOwe: 'You owe', paidUp: 'Paid in full', advance: 'Advance',
  dueBy: 'Pay by', rent: 'Rent', serviceCharge: 'Service charge', discount: 'Discount', adjustment: 'Adjustment', total: 'Total',
  howToPay: 'How to pay', copy: 'Copy', copied: 'Copied', iHavePaid: "I've paid",
  claimIntro: 'Tell the owner how you paid. Your receipt comes after they confirm.',
  paidWith: 'Paid with', trx: 'Transaction ID (TrxID)', paidTo: 'Paid to', amount: 'Amount paid',
  submit: 'Submit claim', back: 'Back', waiting: 'Waiting for owner',
  waitingNote: 'Your payment details are with the owner. The receipt comes after they confirm.',
  confirmed: 'Confirmed', downloadPdf: 'Download PDF receipt', receiptNo: 'Receipt no.', paidOn: 'Paid on', channel: 'Channel',
  remaining: 'Remaining balance', expiredTitle: 'This link has expired',
  expiredBody: 'Ask your building owner to send a new one.',
  errTrx: 'Enter the TrxID from your payment SMS.', errPaidTo: 'Enter who received the cash.',
  errAmount: 'Enter an amount above zero.',
  claimError: {
    duplicate_trx: 'This TrxID has already been used. Check it and try again.',
    nothing_owed: 'Nothing is due on this bill.',
    amount_exceeds_owed: 'The amount is more than what is due.',
    claim_pending: 'You have already told the owner about a payment. Wait for them to confirm it.',
    not_found: 'This link is no longer valid. Ask the owner for a new one.',
    invalid_claim: 'Please check what you entered.',
    failed: 'Could not send. Please try again.',
    network: 'No connection. Please try again.',
  }, bkash: 'bKash', nagad: 'Nagad', rocket: 'Rocket', bank: 'Bank', cash: 'Cash',
};

const bn: typeof en = {
  bill: 'বিল', receipt: 'রসিদ', unit: 'ইউনিট', due: 'পরিশোধযোগ্য', youOwe: 'আপনার বাকি', paidUp: 'সম্পূর্ণ পরিশোধিত', advance: 'অগ্রিম',
  dueBy: 'শেষ তারিখ', rent: 'ভাড়া', serviceCharge: 'সার্ভিস চার্জ', discount: 'ছাড়', adjustment: 'সমন্বয়', total: 'মোট',
  howToPay: 'যেভাবে টাকা দেবেন', copy: 'কপি করুন', copied: 'কপি হয়েছে', iHavePaid: 'আমি পরিশোধ করেছি',
  claimIntro: 'কীভাবে পরিশোধ করেছেন তা মালিককে জানান। মালিক নিশ্চিত করার পর রসিদ পাবেন।',
  paidWith: 'যেভাবে দিয়েছেন', trx: 'TrxID', paidTo: 'কাকে দিয়েছেন', amount: 'পরিশোধের পরিমাণ',
  submit: 'তথ্য জমা দিন', back: 'পেছনে', waiting: 'মালিকের নিশ্চিতকরণের অপেক্ষায়',
  waitingNote: 'আপনার পেমেন্টের তথ্য মালিকের কাছে আছে। মালিক নিশ্চিত করার পর রসিদ পাবেন।',
  confirmed: 'নিশ্চিত', downloadPdf: 'PDF রসিদ ডাউনলোড করুন', receiptNo: 'রসিদ নম্বর', paidOn: 'পরিশোধের তারিখ', channel: 'মাধ্যম',
  remaining: 'অবশিষ্ট বাকি', expiredTitle: 'এই লিংকের মেয়াদ শেষ',
  expiredBody: 'আপনার ভবনের মালিককে নতুন লিংক পাঠাতে বলুন।',
  errTrx: 'পেমেন্টের SMS থেকে TrxID লিখুন।', errPaidTo: 'যিনি টাকা নিয়েছেন তার নাম লিখুন।',
  errAmount: 'শূন্যের বেশি পরিমাণ লিখুন।',
  claimError: {
    duplicate_trx: 'এই TrxID আগে ব্যবহার করা হয়েছে। দেখে আবার চেষ্টা করুন।',
    nothing_owed: 'এই বিলে কিছু বাকি নেই।',
    amount_exceeds_owed: 'পরিমাণ বাকির চেয়ে বেশি।',
    claim_pending: 'আপনি আগেই মালিককে পেমেন্টের কথা জানিয়েছেন। মালিক নিশ্চিত করা পর্যন্ত অপেক্ষা করুন।',
    not_found: 'এই লিংকটি আর কাজ করছে না। মালিকের কাছে নতুন লিংক চান।',
    invalid_claim: 'যা লিখেছেন তা আবার দেখুন।',
    failed: 'পাঠানো যায়নি। আবার চেষ্টা করুন।',
    network: 'ইন্টারনেট নেই। আবার চেষ্টা করুন।',
  }, bkash: 'bKash', nagad: 'Nagad', rocket: 'Rocket', bank: 'ব্যাংক', cash: 'নগদ টাকা',
};

export const strings = { en, bn };
export type Lang = keyof typeof strings;

export const formatDate = (iso: string, lang: Lang) =>
  new Intl.DateTimeFormat(lang === 'bn' ? 'bn-BD' : 'en-GB', {
    day: 'numeric', month: 'short', year: 'numeric', timeZone: 'Asia/Dhaka',
  }).format(new Date(`${iso}T12:00:00+06:00`));

/** Row label for a bill line. A negative adjustment reads as a discount; the note, if any, goes beneath. */
export const billItemLabel = (
  item: { kind: 'rent' | 'serviceCharge' | 'adjustment'; amount: number; note?: string | null },
  t: (typeof strings)['en'],
): { label: string; note: string | null } => ({
  label: item.kind === 'adjustment' ? (item.amount < 0 ? t.discount : t.adjustment) : t[item.kind],
  note: item.kind === 'adjustment' ? (item.note?.trim() || null) : null,
});

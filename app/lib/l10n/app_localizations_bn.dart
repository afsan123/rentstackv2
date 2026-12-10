// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Bengali Bangla (`bn`).
class AppLocalizationsBn extends AppLocalizations {
  AppLocalizationsBn([String locale = 'bn']) : super(locale);

  @override
  String get appName => 'RentStack';

  @override
  String get statusUpcoming => 'আসন্ন';

  @override
  String get statusPaid => 'পরিশোধিত';

  @override
  String get statusConfirmed => 'নিশ্চিত';

  @override
  String get statusDue => 'পরিশোধযোগ্য';

  @override
  String get statusPartial => 'আংশিক পরিশোধিত';

  @override
  String get statusWaiting => 'মালিকের নিশ্চিতকরণের অপেক্ষায়';

  @override
  String get statusOverdue => 'বকেয়া';

  @override
  String get statusNotMatched => 'মেলেনি';

  @override
  String get statusVacant => 'খালি';

  @override
  String get statusOccupied => 'ভাড়া দেওয়া';

  @override
  String get statusNoticeGiven => 'ছাড়ার নোটিশ';

  @override
  String get statusUnderRepair => 'মেরামত চলছে';

  @override
  String get statusInfo => 'নোটিশ';

  @override
  String advanceAmount(String amount) {
    return 'অগ্রিম $amount';
  }

  @override
  String get rent => 'ভাড়া';

  @override
  String get serviceCharge => 'সার্ভিস চার্জ';

  @override
  String get unit => 'ইউনিট';

  @override
  String get receipt => 'রসিদ';

  @override
  String get bill => 'বিল';

  @override
  String get channelBkash => 'bKash';

  @override
  String get channelNagad => 'Nagad';

  @override
  String get channelRocket => 'Rocket';

  @override
  String get channelBank => 'ব্যাংক';

  @override
  String get channelCash => 'নগদ টাকা';

  @override
  String get claimTitle => 'আমি পরিশোধ করেছি';

  @override
  String get claimIntro =>
      'কীভাবে পরিশোধ করেছেন তা মালিককে জানান। মালিক নিশ্চিত করার পর রসিদ পাবেন।';

  @override
  String get paidWith => 'যেভাবে দিয়েছেন';

  @override
  String get trxLabel => 'TrxID';

  @override
  String get trxHelp => 'আপনার ব্যাংক বা ওয়ালেটের নিশ্চিতকরণ SMS-এ এটি পাবেন।';

  @override
  String get trxMissing => 'পেমেন্টের SMS থেকে TrxID লিখুন।';

  @override
  String get trxDuplicate => 'এই TrxID আগেই জমা হয়েছে। নম্বরটি মিলিয়ে দেখুন।';

  @override
  String get paidTo => 'কাকে দিয়েছেন';

  @override
  String get paidToMissing => 'যিনি টাকা নিয়েছেন তার নাম লিখুন।';

  @override
  String get amountPaid => 'পরিশোধের পরিমাণ';

  @override
  String get amountInvalid => 'শূন্যের বেশি পরিমাণ লিখুন।';

  @override
  String get submitClaim => 'তথ্য জমা দিন';

  @override
  String get phoneLabel => 'মোবাইল নম্বর';

  @override
  String get phoneInvalid => '01 দিয়ে শুরু ১১ অঙ্কের মোবাইল নম্বর লিখুন।';

  @override
  String get confirmPayment => 'পেমেন্ট নিশ্চিত করুন';

  @override
  String get doesntMatch => 'মিলছে না';

  @override
  String partialNote(String bill, String left) {
    return 'বিল $bill। নিশ্চিত করলে $left বাকি থাকবে।';
  }

  @override
  String get rejectTitle => 'কেন মিলছে না?';

  @override
  String get rejectHelp => 'ভাড়াটিয়া এটি দেখতে পাবেন।';

  @override
  String get rejectMissing => 'সংক্ষেপে কারণ লিখুন।';

  @override
  String get sendReason => 'কারণ পাঠান';

  @override
  String receiptTitle(String unit) {
    return 'রসিদ · ইউনিট $unit';
  }

  @override
  String get receiptNo => 'রসিদ নম্বর';

  @override
  String get paidOn => 'পরিশোধের তারিখ';

  @override
  String get channel => 'মাধ্যম';

  @override
  String get remainingBalance => 'অবশিষ্ট বাকি';

  @override
  String syncOffline(int count) {
    return 'অফলাইন · $countটি কাজ পরে সিঙ্ক হবে';
  }

  @override
  String syncFailed(int count) {
    return '$countটি কাজ সিঙ্ক হয়নি';
  }

  @override
  String get syncDone => 'সব পরিবর্তন সংরক্ষিত';

  @override
  String get retry => 'আবার চেষ্টা করুন';

  @override
  String get chooseLanguage => 'আপনার ভাষা বেছে নিন';

  @override
  String get tagline => 'ভাড়া, বিল আর ভবনের কাজ এক জায়গায়।';

  @override
  String get continueLabel => 'এগিয়ে যান';

  @override
  String get signInTitle => 'প্রবেশ করুন';

  @override
  String get sendCode => 'কোড পাঠান';

  @override
  String get sendCodeHelp => 'এই নম্বরে SMS-এ ৬ অঙ্কের কোড যাবে।';

  @override
  String get sendCodeBlocked => 'আগে আপনার মোবাইল নম্বর লিখুন।';

  @override
  String get codeLabel => '৬ অঙ্কের কোড';

  @override
  String get demoCodeHelp => 'ডেমো: যেকোনো ৬টি অঙ্ক চলবে।';

  @override
  String get verifyCode => 'কোড যাচাই করুন';

  @override
  String get verifyBlocked => '৬টি অঙ্কই লিখুন।';

  @override
  String get whoAreYou => 'আপনি কে?';

  @override
  String get roleOwner => 'মালিক বা ম্যানেজার';

  @override
  String get roleStaff => 'কেয়ারটেকার';

  @override
  String get roleTenant => 'ভাড়াটিয়া';

  @override
  String get setupBuilding => 'নতুন ভবন যোগ করুন';

  @override
  String get tabHome => 'হোম';

  @override
  String get tabUnits => 'ইউনিট';

  @override
  String get tabMoney => 'টাকা';

  @override
  String get tabMore => 'আরও';

  @override
  String get tabToday => 'আজ';

  @override
  String get tabIssues => 'সমস্যা';

  @override
  String get tabRecord => 'রেকর্ড';

  @override
  String get tabBills => 'বিল';

  @override
  String get buildingStep => 'আপনার ভবন';

  @override
  String get buildingName => 'ভবনের নাম';

  @override
  String get area => 'এলাকা';

  @override
  String get floorsStep => 'তলা ও ইউনিট';

  @override
  String get floors => 'তলা';

  @override
  String get unitsPerFloor => 'প্রতি তলায় ইউনিট';

  @override
  String floorLabel(String floor) {
    return '$floor তলা';
  }

  @override
  String unitsTotal(int count) {
    return '$countটি ইউনিট';
  }

  @override
  String get rentStep => 'প্রতি ইউনিটের ভাড়া';

  @override
  String get rentForAll => 'সব ইউনিটের মাসিক ভাড়া';

  @override
  String get rentPerUnitHelp => 'যে ইউনিটের ভাড়া আলাদা, সেটি বদলান।';

  @override
  String get next => 'পরবর্তী';

  @override
  String get back => 'পেছনে';

  @override
  String get finishSetup => 'সেটআপ শেষ করুন';

  @override
  String get buildingBlocked => 'ভবনের নাম ও এলাকা লিখুন।';

  @override
  String get rentBlocked => 'মাসিক ভাড়া লিখুন।';

  @override
  String decrease(String name) {
    return '$name কমান';
  }

  @override
  String increase(String name) {
    return '$name বাড়ান';
  }

  @override
  String get loadError => 'লোড করা যায়নি। আবার চেষ্টা করতে নিচে টানুন।';

  @override
  String get allBuildings => 'সব ভবন';

  @override
  String get collected => 'আদায় হয়েছে';

  @override
  String ofBilled(String amount) {
    return 'মোট বিল $amount';
  }

  @override
  String updatedNow(String month) {
    return '$month · এইমাত্র হালনাগাদ';
  }

  @override
  String get needsYou => 'আপনার অপেক্ষায়';

  @override
  String get unpaidUnits => 'বকেয়া ইউনিট';

  @override
  String everyonePaid(String month) {
    return '$month মাসের টাকা সবাই দিয়েছেন।';
  }

  @override
  String sendMonthBills(String month) {
    return '$month মাসের বিল পাঠান';
  }

  @override
  String unitCode(String code) {
    return 'ইউনিট $code';
  }

  @override
  String billPeriod(String month, String date) {
    return '$month · শেষ তারিখ $date';
  }

  @override
  String daysLate(int count) {
    return '$count দিন';
  }

  @override
  String confirming(String unit) {
    return 'ইউনিট $unit নিশ্চিত করা হচ্ছে। কয়েক সেকেন্ডে রসিদ যাবে।';
  }

  @override
  String get undo => 'বাতিল করুন';

  @override
  String get needsInternet => 'নিশ্চিত করতে ইন্টারনেট লাগবে';

  @override
  String billTitle(String unit) {
    return 'বিল · ইউনিট $unit';
  }

  @override
  String get stillOwed => 'বাকি আছে';

  @override
  String get billTotal => 'মোট';

  @override
  String get receipts => 'রসিদ';

  @override
  String get adjustment => 'সমন্বয়';

  @override
  String rejectedClaim(String amount, String reason) {
    return '$amount পেমেন্ট মেলেনি: $reason';
  }
}

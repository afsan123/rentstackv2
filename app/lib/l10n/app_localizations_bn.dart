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
  String get claimPending =>
      'আপনি আগেই মালিককে পেমেন্টের কথা জানিয়েছেন। মালিক নিশ্চিত করা পর্যন্ত অপেক্ষা করুন।';

  @override
  String get claimNothingOwed => 'এই বিলে কিছু বাকি নেই।';

  @override
  String get claimExceedsOwed => 'পরিমাণ বাকির চেয়ে বেশি।';

  @override
  String get claimInvalid => 'যা লিখেছেন তা আবার দেখুন।';

  @override
  String get claimNotFound => 'এই বিলটি পাওয়া যায়নি।';

  @override
  String get claimFailed => 'পাঠানো যায়নি। আবার চেষ্টা করুন।';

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
  String get loadError => 'লোড করা যায়নি। পেছনে গিয়ে আবার চেষ্টা করুন।';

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
  String monthBillsTitle(String month) {
    return '$month মাসের বিল';
  }

  @override
  String billsNotSent(int count) {
    return 'এখনও পাঠানো হয়নি · $countটি তৈরি';
  }

  @override
  String billsSent(int count) {
    return '$count জন ভাড়াটিয়াকে পাঠানো হয়েছে';
  }

  @override
  String billsSentNoPhone(int sent, int missing) {
    return '$sent জনকে পাঠানো হয়েছে · $missing জনের মোবাইল নম্বর নেই';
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

  @override
  String get viewPayment => 'পেমেন্ট';

  @override
  String get viewOccupancy => 'ভাড়ার অবস্থা';

  @override
  String get building => 'ভবন';

  @override
  String get noUnits =>
      'এখনো কোনো ইউনিট নেই। বিল শুরু করতে তলা ও ইউনিট যোগ করুন।';

  @override
  String get noTenant => 'এখনো ভাড়াটিয়া নেই।';

  @override
  String get monthlyRent => 'মাসিক ভাড়া';

  @override
  String get addTenant => 'ভাড়াটিয়া যোগ করুন';

  @override
  String get editTenant => 'তথ্য বদলান';

  @override
  String get openBill => 'সর্বশেষ বিল দেখুন';

  @override
  String tenantTitle(String unit) {
    return 'ভাড়াটিয়া · ইউনিট $unit';
  }

  @override
  String get tenantName => 'ভাড়াটিয়ার নাম';

  @override
  String get phoneOptional => 'মোবাইল নম্বর (ঐচ্ছিক)';

  @override
  String get dueDay => 'পরের মাসের যে তারিখে দিতে হবে';

  @override
  String get advanceHeld => 'জমা অগ্রিম (ঐচ্ছিক)';

  @override
  String get saveTenant => 'ভাড়াটিয়া সংরক্ষণ করুন';

  @override
  String get tenantInvalid =>
      'নাম, শূন্যের বেশি ভাড়া এবং ১ থেকে ২৮ এর মধ্যে তারিখ লিখুন।';

  @override
  String get billingRun => 'মাসিক বিল';

  @override
  String previewSummary(int count, String total) {
    return '$countটি বিল · $total';
  }

  @override
  String get previewHelp => 'পরিমাণ দেখে পাঠান। এখনো কিছু পাঠানো হয়নি।';

  @override
  String get sendBills => 'বিল পাঠান';

  @override
  String sentTo(int count) {
    return '$count জন ভাড়াটিয়াকে পাঠানো হয়েছে।';
  }

  @override
  String get deliveryFailedNote =>
      'বিল তৈরি হয়েছে, কিন্তু কিছু বার্তা পাঠানো যায়নি। সেগুলো আবার পাঠানোর চেষ্টা করা হবে।';

  @override
  String noPhoneFor(String name, String unit) {
    return '$name (ইউনিট $unit)-এর মোবাইল নম্বর নেই।';
  }

  @override
  String get addNow => 'এখন যোগ করুন';

  @override
  String allSent(String month) {
    return '$month মাসের সব বিল পাঠানো হয়ে গেছে।';
  }

  @override
  String get done => 'শেষ';

  @override
  String get monthlyReport => 'মাসিক রিপোর্ট';

  @override
  String get billed => 'বিল';

  @override
  String get noBills => 'এখনো কোনো বিল নেই।';

  @override
  String get addAdjustment => 'সমন্বয় যোগ করুন';

  @override
  String get adjustmentReason => 'কিসের জন্য?';

  @override
  String get adjustmentAmount => 'পরিমাণ';

  @override
  String get isDiscount => 'এটি ছাড়';

  @override
  String get saveAdjustment => 'সমন্বয় সংরক্ষণ করুন';

  @override
  String get adjustmentInvalid => 'কিসের জন্য এবং শূন্যের বেশি পরিমাণ লিখুন।';

  @override
  String get paymentDetails => 'পেমেন্টের তথ্য';

  @override
  String get paymentDetailsHelp =>
      'ভাড়াটিয়া সরাসরি আপনাকে এখানে টাকা দেন। RentStack কখনো টাকা রাখে না।';

  @override
  String get copy => 'কপি করুন';

  @override
  String get copied => 'কপি হয়েছে';

  @override
  String get staffTitle => 'কর্মী';

  @override
  String get language => 'ভাষা';

  @override
  String get banglaDigits => 'বাংলা সংখ্যা দেখান';

  @override
  String get darkTheme => 'গাঢ় থিম';

  @override
  String get simulateOffline => 'অফলাইন পরীক্ষা';

  @override
  String get switchRole => 'ভূমিকা বদলান';

  @override
  String get resetDemo => 'ডেমো তথ্য আগের অবস্থায় নিন';

  @override
  String get resetDone => 'ডেমো তথ্য আগের অবস্থায় ফিরেছে';

  @override
  String get pinTitle => 'আপনার PIN দিন';

  @override
  String get pinHint => 'ডেমো PIN: 1234';

  @override
  String get pinWrong => 'PIN ভুল। আবার দিন।';

  @override
  String get pinDelete => 'একটি অঙ্ক মুছুন';

  @override
  String get recordCash => 'নগদ টাকা লিখুন';

  @override
  String get reportIssue => 'সমস্যা জানান';

  @override
  String get tasks => 'করণীয়';

  @override
  String collectFrom(String unit) {
    return 'ইউনিট $unit থেকে টাকা নিন';
  }

  @override
  String get nothingToDo => 'কোনো কাজ বাকি নেই।';

  @override
  String get chooseBill => 'কে টাকা দিলেন?';

  @override
  String get cashReceived => 'পাওয়া টাকা';

  @override
  String get cashSent => 'নিশ্চিত করতে মালিকের কাছে পাঠানো হয়েছে';

  @override
  String get nothingToCollect => 'এখন কোনো বকেয়া বিল নেই।';

  @override
  String get addPhoto => 'ছবি যোগ করুন';

  @override
  String get photoAdded => 'ছবি যোগ হয়েছে';

  @override
  String get whatIsWrong => 'কী সমস্যা?';

  @override
  String get catWater => 'পানি';

  @override
  String get catElectricity => 'বিদ্যুৎ';

  @override
  String get catGas => 'গ্যাস';

  @override
  String get catLift => 'লিফট';

  @override
  String get catOther => 'অন্যান্য';

  @override
  String get noteOptional => 'বিবরণ (ঐচ্ছিক)';

  @override
  String get sendReport => 'রিপোর্ট পাঠান';

  @override
  String get chooseCategory => 'আগে সমস্যার ধরন বেছে নিন।';

  @override
  String get issueSent => 'সমস্যা জানানো হয়েছে';

  @override
  String get noIssues => 'কোনো সমস্যা জানানো হয়নি।';

  @override
  String get issueNew => 'নতুন';

  @override
  String get issueAssigned => 'দায়িত্ব দেওয়া';

  @override
  String get issueInProgress => 'কাজ চলছে';

  @override
  String get issueDone => 'সম্পন্ন';

  @override
  String get issueClosed => 'বন্ধ';

  @override
  String get actAssign => 'দায়িত্ব দিন';

  @override
  String get actStart => 'কাজ শুরু করুন';

  @override
  String get actDone => 'সম্পন্ন করুন';

  @override
  String get actClose => 'বন্ধ করুন';

  @override
  String get issueTitle => 'সমস্যা';

  @override
  String get issuesTitle => 'সমস্যা';

  @override
  String get youOwe => 'আপনার বাকি';

  @override
  String get youOweNothing => 'এখন আপনার কোনো বাকি নেই।';

  @override
  String get iHavePaid => 'আমি পরিশোধ করেছি';

  @override
  String get howToPay => 'যেভাবে টাকা দেবেন';

  @override
  String get yourBills => 'আপনার বিল';

  @override
  String get waitingNote =>
      'আপনার পেমেন্টের তথ্য মালিকের কাছে আছে। মালিক নিশ্চিত করার পর রসিদ পাবেন।';

  @override
  String get claimSent => 'মালিকের কাছে পাঠানো হয়েছে';

  @override
  String get openIssues => 'আপনার চলমান সমস্যা';

  @override
  String get tileDue => 'বাকি';

  @override
  String get tilePartial => 'আংশিক';

  @override
  String get tileWaiting => 'যাচাই বাকি';

  @override
  String get tileOccupied => 'ভাড়ায়';

  @override
  String get tileLeaving => 'ছাড়ছেন';

  @override
  String get tileRepair => 'মেরামত';

  @override
  String flatsLate(Object count) {
    return '$countটি ফ্ল্যাটের ভাড়া বকেয়া';
  }

  @override
  String get lastReceipt => 'শেষ রসিদ';

  @override
  String get exitHint => 'বের হতে আবার ব্যাক চাপুন';

  @override
  String get discardTitle => 'পরিবর্তন বাতিল করবেন?';

  @override
  String get discardBody => 'আপনি যা লিখেছেন তা মুছে যাবে।';

  @override
  String get keepEditing => 'লেখা চালিয়ে যান';

  @override
  String get discard => 'বাতিল করুন';

  @override
  String get signInWithPhone => 'ফোন';

  @override
  String get signInWithEmail => 'ইমেইল';

  @override
  String get emailLabel => 'ইমেইল ঠিকানা';

  @override
  String get emailInvalid => 'সঠিক ইমেইল ঠিকানা দিন।';

  @override
  String get sendCodeHelpEmail => 'এই ঠিকানায় ইমেইলে ৬ সংখ্যার কোড যাবে।';

  @override
  String get sendCodeBlockedEmail => 'আগে আপনার ইমেইল ঠিকানা দিন।';

  @override
  String codeSentTo(String target) {
    return 'কোড পাঠানো হয়েছে $target-এ।';
  }

  @override
  String get codeTooSoon =>
      'অনেকবার চেষ্টা হয়েছে। কিছুক্ষণ পরে আবার চেষ্টা করুন।';

  @override
  String get codeWrong => 'কোডটি ভুল বা মেয়াদ শেষ। ফিরে গিয়ে নতুন কোড পাঠান।';

  @override
  String get codeFailed =>
      'সার্ভারে পৌঁছানো যায়নি। ইন্টারনেট দেখে আবার চেষ্টা করুন।';

  @override
  String get roleManager => 'ম্যানেজার';

  @override
  String get invitationsTitle => 'আমন্ত্রণ';

  @override
  String get acceptInvite => 'গ্রহণ করুন';

  @override
  String get noRolesYet =>
      'আপনি এখনও কোনো ভবনের সাথে যুক্ত নন। নিজের ভবন তৈরি করুন, অথবা মালিককে এই ফোন নম্বর বা ইমেইলে আমন্ত্রণ পাঠাতে বলুন।';

  @override
  String get accountLoadFailed => 'আপনার ভবন লোড করা যায়নি। ইন্টারনেট দেখুন।';

  @override
  String get inviteInvalid => 'এই আমন্ত্রণটি আর বৈধ নয়।';

  @override
  String get signOut => 'সাইন আউট';

  @override
  String get inviteMember => 'কাউকে আমন্ত্রণ জানান';

  @override
  String get inviteHelp =>
      'এই ফোন নম্বর বা ইমেইল দিয়ে সাইন ইন করলেই তারা যুক্ত হবেন।';

  @override
  String get inviteSaved => 'আমন্ত্রণ সংরক্ষিত হয়েছে।';

  @override
  String get inviteSend => 'আমন্ত্রণ সংরক্ষণ করুন';

  @override
  String get inviteFailed => 'আমন্ত্রণ সংরক্ষণ করা যায়নি।';
}

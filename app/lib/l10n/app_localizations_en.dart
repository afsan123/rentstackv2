// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'RentStack';

  @override
  String get statusUpcoming => 'Upcoming';

  @override
  String get statusPaid => 'Paid';

  @override
  String get statusConfirmed => 'Confirmed';

  @override
  String get statusDue => 'Due';

  @override
  String get statusPartial => 'Partly paid';

  @override
  String get statusWaiting => 'Waiting for owner';

  @override
  String get statusOverdue => 'Overdue';

  @override
  String get statusNotMatched => 'Not matched';

  @override
  String get statusVacant => 'Vacant';

  @override
  String get statusOccupied => 'Occupied';

  @override
  String get statusNoticeGiven => 'Notice given';

  @override
  String get statusUnderRepair => 'Under repair';

  @override
  String get statusInfo => 'Notice';

  @override
  String advanceAmount(String amount) {
    return 'Advance $amount';
  }

  @override
  String get rent => 'Rent';

  @override
  String get serviceCharge => 'Service charge';

  @override
  String get unit => 'Unit';

  @override
  String get receipt => 'Receipt';

  @override
  String get bill => 'Bill';

  @override
  String get channelBkash => 'bKash';

  @override
  String get channelNagad => 'Nagad';

  @override
  String get channelRocket => 'Rocket';

  @override
  String get channelBank => 'Bank';

  @override
  String get channelCash => 'Cash';

  @override
  String get claimTitle => 'I\'ve paid';

  @override
  String get claimIntro =>
      'Tell the owner how you paid. Your receipt comes after they confirm.';

  @override
  String get paidWith => 'Paid with';

  @override
  String get trxLabel => 'Transaction ID (TrxID)';

  @override
  String get trxHelp =>
      'Find it in the confirmation SMS from your bank or wallet.';

  @override
  String get trxMissing => 'Enter the TrxID from your payment SMS.';

  @override
  String get trxDuplicate =>
      'This TrxID was already submitted. Check the number.';

  @override
  String get paidTo => 'Paid to';

  @override
  String get paidToMissing => 'Enter who received the cash.';

  @override
  String get amountPaid => 'Amount paid';

  @override
  String get amountInvalid => 'Enter an amount above zero.';

  @override
  String get submitClaim => 'Submit claim';

  @override
  String get phoneLabel => 'Mobile number';

  @override
  String get phoneInvalid =>
      'Enter an 11-digit mobile number starting with 01.';

  @override
  String get confirmPayment => 'Confirm payment';

  @override
  String get doesntMatch => 'Doesn\'t match';

  @override
  String partialNote(String bill, String left) {
    return 'Bill is $bill. This will leave $left due.';
  }

  @override
  String get rejectTitle => 'Why doesn\'t it match?';

  @override
  String get rejectHelp => 'The tenant will see this.';

  @override
  String get rejectMissing => 'Write a short reason.';

  @override
  String get sendReason => 'Send reason';

  @override
  String receiptTitle(String unit) {
    return 'Receipt · unit $unit';
  }

  @override
  String get receiptNo => 'Receipt no.';

  @override
  String get paidOn => 'Paid on';

  @override
  String get channel => 'Channel';

  @override
  String get remainingBalance => 'Remaining balance';

  @override
  String syncOffline(int count) {
    return 'Offline · $count actions will sync';
  }

  @override
  String syncFailed(int count) {
    return '$count actions didn\'t sync';
  }

  @override
  String get syncDone => 'All changes saved';

  @override
  String get retry => 'Retry';

  @override
  String get chooseLanguage => 'Choose your language';

  @override
  String get tagline => 'Rent, bills and building work in one place.';

  @override
  String get continueLabel => 'Continue';

  @override
  String get signInTitle => 'Sign in';

  @override
  String get sendCode => 'Send code';

  @override
  String get sendCodeHelp => 'A 6-digit code goes to this number by SMS.';

  @override
  String get sendCodeBlocked => 'Enter your mobile number first.';

  @override
  String get codeLabel => '6-digit code';

  @override
  String get demoCodeHelp => 'Demo: any 6 digits work.';

  @override
  String get verifyCode => 'Verify code';

  @override
  String get verifyBlocked => 'Enter all 6 digits.';

  @override
  String get whoAreYou => 'Who are you?';

  @override
  String get roleOwner => 'Owner or manager';

  @override
  String get roleStaff => 'Caretaker';

  @override
  String get roleTenant => 'Tenant';

  @override
  String get setupBuilding => 'Set up a new building';

  @override
  String get tabHome => 'Home';

  @override
  String get tabUnits => 'Units';

  @override
  String get tabMoney => 'Money';

  @override
  String get tabMore => 'More';

  @override
  String get tabToday => 'Today';

  @override
  String get tabIssues => 'Issues';

  @override
  String get tabRecord => 'Record';

  @override
  String get tabBills => 'Bills';

  @override
  String get buildingStep => 'Your building';

  @override
  String get buildingName => 'Building name';

  @override
  String get area => 'Area';

  @override
  String get floorsStep => 'Floors and units';

  @override
  String get floors => 'Floors';

  @override
  String get unitsPerFloor => 'Units per floor';

  @override
  String floorLabel(String floor) {
    return 'Floor $floor';
  }

  @override
  String unitsTotal(int count) {
    return '$count units';
  }

  @override
  String get rentStep => 'Rent per unit';

  @override
  String get rentForAll => 'Monthly rent for every unit';

  @override
  String get rentPerUnitHelp => 'Change any unit that is different.';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get finishSetup => 'Finish setup';

  @override
  String get buildingBlocked => 'Enter the building name and area.';

  @override
  String get rentBlocked => 'Enter the monthly rent.';

  @override
  String decrease(String name) {
    return 'Decrease $name';
  }

  @override
  String increase(String name) {
    return 'Increase $name';
  }

  @override
  String get loadError => 'Couldn\'t load this. Pull down to try again.';

  @override
  String get allBuildings => 'All buildings';

  @override
  String get collected => 'Collected';

  @override
  String ofBilled(String amount) {
    return 'of $amount billed';
  }

  @override
  String updatedNow(String month) {
    return '$month · updated just now';
  }

  @override
  String get needsYou => 'Needs you';

  @override
  String get unpaidUnits => 'Unpaid units';

  @override
  String everyonePaid(String month) {
    return 'Everyone has paid for $month.';
  }

  @override
  String sendMonthBills(String month) {
    return 'Send $month bills';
  }

  @override
  String unitCode(String code) {
    return 'Unit $code';
  }

  @override
  String billPeriod(String month, String date) {
    return '$month · Due $date';
  }

  @override
  String daysLate(int count) {
    return '$count days';
  }

  @override
  String confirming(String unit) {
    return 'Confirming unit $unit. The receipt goes out in a few seconds.';
  }

  @override
  String get undo => 'Undo';

  @override
  String get needsInternet => 'Needs internet to confirm';

  @override
  String billTitle(String unit) {
    return 'Bill · unit $unit';
  }

  @override
  String get stillOwed => 'Still owed';

  @override
  String get billTotal => 'Total';

  @override
  String get receipts => 'Receipts';

  @override
  String get adjustment => 'Adjustment';

  @override
  String rejectedClaim(String amount, String reason) {
    return 'Payment of $amount did not match: $reason';
  }
}

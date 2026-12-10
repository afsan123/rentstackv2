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
}

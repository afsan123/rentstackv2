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
  String get claimPending =>
      'You have already told the owner about a payment. Wait for them to confirm it.';

  @override
  String get claimNothingOwed => 'Nothing is due on this bill.';

  @override
  String get claimExceedsOwed => 'The amount is more than what is due.';

  @override
  String get claimInvalid => 'Please check what you entered.';

  @override
  String get claimNotFound => 'This bill could not be found.';

  @override
  String get claimFailed => 'Could not send. Please try again.';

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
  String get loadError => 'Couldn\'t load this. Go back and try again.';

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
  String monthBillsTitle(String month) {
    return '$month bills';
  }

  @override
  String billsNotSent(int count) {
    return 'Not sent yet · $count ready';
  }

  @override
  String billsSent(int count) {
    return 'Sent to $count tenants';
  }

  @override
  String billsSentNoPhone(int sent, int missing) {
    return 'Sent to $sent · $missing without a phone number';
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

  @override
  String get viewPayment => 'Payment';

  @override
  String get viewOccupancy => 'Occupancy';

  @override
  String get building => 'Building';

  @override
  String get noUnits => 'No units yet. Add floors and units to start billing.';

  @override
  String get noTenant => 'No tenant yet.';

  @override
  String get monthlyRent => 'Monthly rent';

  @override
  String get addTenant => 'Add tenant';

  @override
  String get editTenant => 'Edit tenant';

  @override
  String get openBill => 'Open latest bill';

  @override
  String tenantTitle(String unit) {
    return 'Tenant · unit $unit';
  }

  @override
  String get tenantName => 'Tenant name';

  @override
  String get phoneOptional => 'Mobile number (optional)';

  @override
  String get dueDay => 'Due day of the following month';

  @override
  String get advanceHeld => 'Advance held (optional)';

  @override
  String get saveTenant => 'Save tenant';

  @override
  String get tenantInvalid =>
      'Enter a name, a rent above zero and a due day from 1 to 28.';

  @override
  String get billingRun => 'Billing run';

  @override
  String previewSummary(int count, String total) {
    return '$count bills · $total';
  }

  @override
  String get previewHelp =>
      'Check the amounts, then send. Nothing has gone out yet.';

  @override
  String get sendBills => 'Send bills';

  @override
  String sentTo(int count) {
    return 'Sent to $count tenants.';
  }

  @override
  String get deliveryFailedNote =>
      'The bills were created, but some messages could not be sent. They will be tried again.';

  @override
  String noPhoneFor(String name, String unit) {
    return '$name (unit $unit) has no phone number.';
  }

  @override
  String get addNow => 'Add now';

  @override
  String allSent(String month) {
    return 'All bills for $month are already sent.';
  }

  @override
  String get done => 'Done';

  @override
  String get monthlyReport => 'Monthly report';

  @override
  String get billed => 'Billed';

  @override
  String get noBills => 'No bills yet.';

  @override
  String get addAdjustment => 'Add adjustment';

  @override
  String get adjustmentReason => 'What is it for?';

  @override
  String get adjustmentAmount => 'Amount';

  @override
  String get isDiscount => 'This is a discount';

  @override
  String get saveAdjustment => 'Save adjustment';

  @override
  String get adjustmentInvalid =>
      'Write what it is for and an amount above zero.';

  @override
  String get paymentDetails => 'Payment details';

  @override
  String get paymentDetailsHelp =>
      'Tenants pay you directly on these. RentStack never holds the money.';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get staffTitle => 'Staff';

  @override
  String get language => 'Language';

  @override
  String get banglaDigits => 'Show Bangla digits';

  @override
  String get darkTheme => 'Dark theme';

  @override
  String get simulateOffline => 'Simulate offline';

  @override
  String get switchRole => 'Switch role';

  @override
  String get resetDemo => 'Reset demo data';

  @override
  String get resetDone => 'Demo data reset';

  @override
  String get pinTitle => 'Enter your PIN';

  @override
  String get pinHint => 'Demo PIN: 1234';

  @override
  String get pinWrong => 'Wrong PIN. Try again.';

  @override
  String get pinDelete => 'Delete digit';

  @override
  String get recordCash => 'Record cash';

  @override
  String get reportIssue => 'Report issue';

  @override
  String get tasks => 'To do';

  @override
  String collectFrom(String unit) {
    return 'Collect from unit $unit';
  }

  @override
  String get nothingToDo => 'Nothing waiting. All clear.';

  @override
  String get chooseBill => 'Who paid?';

  @override
  String get cashReceived => 'Cash received';

  @override
  String get cashSent => 'Sent to the owner to confirm';

  @override
  String get nothingToCollect => 'No unpaid bills right now.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get photoAdded => 'Photo added';

  @override
  String get whatIsWrong => 'What is wrong?';

  @override
  String get catWater => 'Water';

  @override
  String get catElectricity => 'Electricity';

  @override
  String get catGas => 'Gas';

  @override
  String get catLift => 'Lift';

  @override
  String get catOther => 'Other';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get sendReport => 'Send report';

  @override
  String get chooseCategory => 'Choose what is wrong first.';

  @override
  String get issueSent => 'Issue reported';

  @override
  String get noIssues => 'No issues reported.';

  @override
  String get issueNew => 'New';

  @override
  String get issueAssigned => 'Assigned';

  @override
  String get issueInProgress => 'In progress';

  @override
  String get issueDone => 'Done';

  @override
  String get issueClosed => 'Closed';

  @override
  String get actAssign => 'Assign';

  @override
  String get actStart => 'Start work';

  @override
  String get actDone => 'Mark done';

  @override
  String get actClose => 'Close issue';

  @override
  String get issueTitle => 'Issue';

  @override
  String get issuesTitle => 'Issues';

  @override
  String get youOwe => 'You owe';

  @override
  String get youOweNothing => 'You owe nothing right now.';

  @override
  String get iHavePaid => 'I\'ve paid';

  @override
  String get howToPay => 'How to pay';

  @override
  String get yourBills => 'Your bills';

  @override
  String get waitingNote =>
      'Your payment details are with the owner. The receipt comes after they confirm.';

  @override
  String get claimSent => 'Sent to the owner';

  @override
  String get openIssues => 'Your open issues';

  @override
  String get tileDue => 'Due';

  @override
  String get tilePartial => 'Part paid';

  @override
  String get tileWaiting => 'To check';

  @override
  String get tileOccupied => 'Rented';

  @override
  String get tileLeaving => 'Leaving';

  @override
  String get tileRepair => 'Repairs';

  @override
  String flatsLate(Object count) {
    return '$count overdue';
  }

  @override
  String get lastReceipt => 'Last receipt';

  @override
  String get exitHint => 'Press back again to exit';

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discardBody => 'What you typed will be lost.';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get discard => 'Discard';

  @override
  String get signInWithPhone => 'Phone';

  @override
  String get signInWithEmail => 'Email';

  @override
  String get emailLabel => 'Email address';

  @override
  String get emailInvalid => 'Enter a valid email address.';

  @override
  String get sendCodeHelpEmail =>
      'A 6-digit code goes to this address by email.';

  @override
  String get sendCodeBlockedEmail => 'Enter your email address first.';

  @override
  String codeSentTo(String target) {
    return 'Code sent to $target.';
  }

  @override
  String get codeTooSoon => 'Too many tries. Wait a little and try again.';

  @override
  String get codeWrong =>
      'That code is wrong or has expired. Go back and send a new one.';

  @override
  String get codeFailed =>
      'Could not reach the server. Check your connection and try again.';

  @override
  String get roleManager => 'Manager';

  @override
  String get invitationsTitle => 'Invitations';

  @override
  String get acceptInvite => 'Accept';

  @override
  String get noRolesYet =>
      'You are not part of any building yet. Set up yours, or ask an owner to invite you with this phone number or email.';

  @override
  String get accountLoadFailed =>
      'Could not load your buildings. Check your connection.';

  @override
  String get inviteInvalid => 'This invitation is no longer valid.';

  @override
  String get signOut => 'Sign out';

  @override
  String get inviteMember => 'Invite someone';

  @override
  String get inviteHelp =>
      'They join when they sign in with this phone number or email.';

  @override
  String get inviteSaved => 'Invitation saved.';

  @override
  String get inviteSend => 'Save invitation';

  @override
  String get inviteFailed => 'Could not save the invitation.';
}

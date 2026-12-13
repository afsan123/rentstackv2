import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bn.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bn'),
    Locale('en'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'RentStack'**
  String get appName;

  /// No description provided for @statusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Upcoming'**
  String get statusUpcoming;

  /// No description provided for @statusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get statusPaid;

  /// No description provided for @statusConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get statusConfirmed;

  /// No description provided for @statusDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get statusDue;

  /// No description provided for @statusPartial.
  ///
  /// In en, this message translates to:
  /// **'Partly paid'**
  String get statusPartial;

  /// No description provided for @statusWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for owner'**
  String get statusWaiting;

  /// No description provided for @statusOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get statusOverdue;

  /// No description provided for @statusNotMatched.
  ///
  /// In en, this message translates to:
  /// **'Not matched'**
  String get statusNotMatched;

  /// No description provided for @statusVacant.
  ///
  /// In en, this message translates to:
  /// **'Vacant'**
  String get statusVacant;

  /// No description provided for @statusOccupied.
  ///
  /// In en, this message translates to:
  /// **'Occupied'**
  String get statusOccupied;

  /// No description provided for @statusNoticeGiven.
  ///
  /// In en, this message translates to:
  /// **'Notice given'**
  String get statusNoticeGiven;

  /// No description provided for @statusUnderRepair.
  ///
  /// In en, this message translates to:
  /// **'Under repair'**
  String get statusUnderRepair;

  /// No description provided for @statusInfo.
  ///
  /// In en, this message translates to:
  /// **'Notice'**
  String get statusInfo;

  /// No description provided for @advanceAmount.
  ///
  /// In en, this message translates to:
  /// **'Advance {amount}'**
  String advanceAmount(String amount);

  /// No description provided for @rent.
  ///
  /// In en, this message translates to:
  /// **'Rent'**
  String get rent;

  /// No description provided for @serviceCharge.
  ///
  /// In en, this message translates to:
  /// **'Service charge'**
  String get serviceCharge;

  /// No description provided for @unit.
  ///
  /// In en, this message translates to:
  /// **'Unit'**
  String get unit;

  /// No description provided for @receipt.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receipt;

  /// No description provided for @bill.
  ///
  /// In en, this message translates to:
  /// **'Bill'**
  String get bill;

  /// No description provided for @channelBkash.
  ///
  /// In en, this message translates to:
  /// **'bKash'**
  String get channelBkash;

  /// No description provided for @channelNagad.
  ///
  /// In en, this message translates to:
  /// **'Nagad'**
  String get channelNagad;

  /// No description provided for @channelRocket.
  ///
  /// In en, this message translates to:
  /// **'Rocket'**
  String get channelRocket;

  /// No description provided for @channelBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get channelBank;

  /// No description provided for @channelCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get channelCash;

  /// No description provided for @claimTitle.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid'**
  String get claimTitle;

  /// No description provided for @claimIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell the owner how you paid. Your receipt comes after they confirm.'**
  String get claimIntro;

  /// No description provided for @paidWith.
  ///
  /// In en, this message translates to:
  /// **'Paid with'**
  String get paidWith;

  /// No description provided for @trxLabel.
  ///
  /// In en, this message translates to:
  /// **'Transaction ID (TrxID)'**
  String get trxLabel;

  /// No description provided for @trxHelp.
  ///
  /// In en, this message translates to:
  /// **'Find it in the confirmation SMS from your bank or wallet.'**
  String get trxHelp;

  /// No description provided for @trxMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter the TrxID from your payment SMS.'**
  String get trxMissing;

  /// No description provided for @trxDuplicate.
  ///
  /// In en, this message translates to:
  /// **'This TrxID was already submitted. Check the number.'**
  String get trxDuplicate;

  /// No description provided for @claimPending.
  ///
  /// In en, this message translates to:
  /// **'You have already told the owner about a payment. Wait for them to confirm it.'**
  String get claimPending;

  /// No description provided for @claimNothingOwed.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due on this bill.'**
  String get claimNothingOwed;

  /// No description provided for @claimExceedsOwed.
  ///
  /// In en, this message translates to:
  /// **'The amount is more than what is due.'**
  String get claimExceedsOwed;

  /// No description provided for @claimInvalid.
  ///
  /// In en, this message translates to:
  /// **'Please check what you entered.'**
  String get claimInvalid;

  /// No description provided for @claimNotFound.
  ///
  /// In en, this message translates to:
  /// **'This bill could not be found.'**
  String get claimNotFound;

  /// No description provided for @claimFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send. Please try again.'**
  String get claimFailed;

  /// No description provided for @paidTo.
  ///
  /// In en, this message translates to:
  /// **'Paid to'**
  String get paidTo;

  /// No description provided for @paidToMissing.
  ///
  /// In en, this message translates to:
  /// **'Enter who received the cash.'**
  String get paidToMissing;

  /// No description provided for @amountPaid.
  ///
  /// In en, this message translates to:
  /// **'Amount paid'**
  String get amountPaid;

  /// No description provided for @amountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount above zero.'**
  String get amountInvalid;

  /// No description provided for @submitClaim.
  ///
  /// In en, this message translates to:
  /// **'Submit claim'**
  String get submitClaim;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an 11-digit mobile number starting with 01.'**
  String get phoneInvalid;

  /// No description provided for @confirmPayment.
  ///
  /// In en, this message translates to:
  /// **'Confirm payment'**
  String get confirmPayment;

  /// No description provided for @doesntMatch.
  ///
  /// In en, this message translates to:
  /// **'Doesn\'t match'**
  String get doesntMatch;

  /// No description provided for @partialNote.
  ///
  /// In en, this message translates to:
  /// **'Bill is {bill}. This will leave {left} due.'**
  String partialNote(String bill, String left);

  /// No description provided for @rejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Why doesn\'t it match?'**
  String get rejectTitle;

  /// No description provided for @rejectHelp.
  ///
  /// In en, this message translates to:
  /// **'The tenant will see this.'**
  String get rejectHelp;

  /// No description provided for @rejectMissing.
  ///
  /// In en, this message translates to:
  /// **'Write a short reason.'**
  String get rejectMissing;

  /// No description provided for @sendReason.
  ///
  /// In en, this message translates to:
  /// **'Send reason'**
  String get sendReason;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt · unit {unit}'**
  String receiptTitle(String unit);

  /// No description provided for @receiptNo.
  ///
  /// In en, this message translates to:
  /// **'Receipt no.'**
  String get receiptNo;

  /// No description provided for @paidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get paidOn;

  /// No description provided for @channel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get channel;

  /// No description provided for @remainingBalance.
  ///
  /// In en, this message translates to:
  /// **'Remaining balance'**
  String get remainingBalance;

  /// No description provided for @syncOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline · {count} actions will sync'**
  String syncOffline(int count);

  /// No description provided for @syncFailed.
  ///
  /// In en, this message translates to:
  /// **'{count} actions didn\'t sync'**
  String syncFailed(int count);

  /// No description provided for @syncDone.
  ///
  /// In en, this message translates to:
  /// **'All changes saved'**
  String get syncDone;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @chooseLanguage.
  ///
  /// In en, this message translates to:
  /// **'Choose your language'**
  String get chooseLanguage;

  /// No description provided for @tagline.
  ///
  /// In en, this message translates to:
  /// **'Rent, bills and building work in one place.'**
  String get tagline;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signInTitle;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get sendCode;

  /// No description provided for @sendCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'A 6-digit code goes to this number by SMS.'**
  String get sendCodeHelp;

  /// No description provided for @sendCodeBlocked.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number first.'**
  String get sendCodeBlocked;

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get codeLabel;

  /// No description provided for @demoCodeHelp.
  ///
  /// In en, this message translates to:
  /// **'Demo: any 6 digits work.'**
  String get demoCodeHelp;

  /// No description provided for @verifyCode.
  ///
  /// In en, this message translates to:
  /// **'Verify code'**
  String get verifyCode;

  /// No description provided for @verifyBlocked.
  ///
  /// In en, this message translates to:
  /// **'Enter all 6 digits.'**
  String get verifyBlocked;

  /// No description provided for @whoAreYou.
  ///
  /// In en, this message translates to:
  /// **'Who are you?'**
  String get whoAreYou;

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner or manager'**
  String get roleOwner;

  /// No description provided for @roleStaff.
  ///
  /// In en, this message translates to:
  /// **'Caretaker'**
  String get roleStaff;

  /// No description provided for @roleTenant.
  ///
  /// In en, this message translates to:
  /// **'Tenant'**
  String get roleTenant;

  /// No description provided for @setupBuilding.
  ///
  /// In en, this message translates to:
  /// **'Set up a new building'**
  String get setupBuilding;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabUnits.
  ///
  /// In en, this message translates to:
  /// **'Units'**
  String get tabUnits;

  /// No description provided for @tabMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get tabMoney;

  /// No description provided for @tabMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get tabMore;

  /// No description provided for @tabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get tabToday;

  /// No description provided for @tabIssues.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get tabIssues;

  /// No description provided for @tabRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get tabRecord;

  /// No description provided for @tabBills.
  ///
  /// In en, this message translates to:
  /// **'Bills'**
  String get tabBills;

  /// No description provided for @buildingStep.
  ///
  /// In en, this message translates to:
  /// **'Your building'**
  String get buildingStep;

  /// No description provided for @buildingName.
  ///
  /// In en, this message translates to:
  /// **'Building name'**
  String get buildingName;

  /// No description provided for @area.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get area;

  /// No description provided for @floorsStep.
  ///
  /// In en, this message translates to:
  /// **'Floors and units'**
  String get floorsStep;

  /// No description provided for @floors.
  ///
  /// In en, this message translates to:
  /// **'Floors'**
  String get floors;

  /// No description provided for @unitsPerFloor.
  ///
  /// In en, this message translates to:
  /// **'Units per floor'**
  String get unitsPerFloor;

  /// No description provided for @floorLabel.
  ///
  /// In en, this message translates to:
  /// **'Floor {floor}'**
  String floorLabel(String floor);

  /// No description provided for @unitsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} units'**
  String unitsTotal(int count);

  /// No description provided for @rentStep.
  ///
  /// In en, this message translates to:
  /// **'Rent per unit'**
  String get rentStep;

  /// No description provided for @rentForAll.
  ///
  /// In en, this message translates to:
  /// **'Monthly rent for every unit'**
  String get rentForAll;

  /// No description provided for @rentPerUnitHelp.
  ///
  /// In en, this message translates to:
  /// **'Change any unit that is different.'**
  String get rentPerUnitHelp;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @finishSetup.
  ///
  /// In en, this message translates to:
  /// **'Finish setup'**
  String get finishSetup;

  /// No description provided for @buildingBlocked.
  ///
  /// In en, this message translates to:
  /// **'Enter the building name and area.'**
  String get buildingBlocked;

  /// No description provided for @rentBlocked.
  ///
  /// In en, this message translates to:
  /// **'Enter the monthly rent.'**
  String get rentBlocked;

  /// No description provided for @decrease.
  ///
  /// In en, this message translates to:
  /// **'Decrease {name}'**
  String decrease(String name);

  /// No description provided for @increase.
  ///
  /// In en, this message translates to:
  /// **'Increase {name}'**
  String increase(String name);

  /// No description provided for @loadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this. Go back and try again.'**
  String get loadError;

  /// No description provided for @allBuildings.
  ///
  /// In en, this message translates to:
  /// **'All buildings'**
  String get allBuildings;

  /// No description provided for @collected.
  ///
  /// In en, this message translates to:
  /// **'Collected'**
  String get collected;

  /// No description provided for @ofBilled.
  ///
  /// In en, this message translates to:
  /// **'of {amount} billed'**
  String ofBilled(String amount);

  /// No description provided for @updatedNow.
  ///
  /// In en, this message translates to:
  /// **'{month} · updated just now'**
  String updatedNow(String month);

  /// No description provided for @needsYou.
  ///
  /// In en, this message translates to:
  /// **'Needs you'**
  String get needsYou;

  /// No description provided for @unpaidUnits.
  ///
  /// In en, this message translates to:
  /// **'Unpaid units'**
  String get unpaidUnits;

  /// No description provided for @everyonePaid.
  ///
  /// In en, this message translates to:
  /// **'Everyone has paid for {month}.'**
  String everyonePaid(String month);

  /// No description provided for @monthBillsTitle.
  ///
  /// In en, this message translates to:
  /// **'{month} bills'**
  String monthBillsTitle(String month);

  /// No description provided for @billsNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent yet · {count} ready'**
  String billsNotSent(int count);

  /// No description provided for @billsSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to {count} tenants'**
  String billsSent(int count);

  /// No description provided for @billsSentNoPhone.
  ///
  /// In en, this message translates to:
  /// **'Sent to {sent} · {missing} without a phone number'**
  String billsSentNoPhone(int sent, int missing);

  /// No description provided for @unitCode.
  ///
  /// In en, this message translates to:
  /// **'Unit {code}'**
  String unitCode(String code);

  /// No description provided for @billPeriod.
  ///
  /// In en, this message translates to:
  /// **'{month} · Due {date}'**
  String billPeriod(String month, String date);

  /// No description provided for @daysLate.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String daysLate(int count);

  /// No description provided for @confirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming unit {unit}. The receipt goes out in a few seconds.'**
  String confirming(String unit);

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @needsInternet.
  ///
  /// In en, this message translates to:
  /// **'Needs internet to confirm'**
  String get needsInternet;

  /// No description provided for @billTitle.
  ///
  /// In en, this message translates to:
  /// **'Bill · unit {unit}'**
  String billTitle(String unit);

  /// No description provided for @stillOwed.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get stillOwed;

  /// No description provided for @billTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get billTotal;

  /// No description provided for @receipts.
  ///
  /// In en, this message translates to:
  /// **'Receipts'**
  String get receipts;

  /// No description provided for @adjustment.
  ///
  /// In en, this message translates to:
  /// **'Adjustment'**
  String get adjustment;

  /// No description provided for @rejectedClaim.
  ///
  /// In en, this message translates to:
  /// **'Payment of {amount} did not match: {reason}'**
  String rejectedClaim(String amount, String reason);

  /// No description provided for @viewPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get viewPayment;

  /// No description provided for @viewOccupancy.
  ///
  /// In en, this message translates to:
  /// **'Occupancy'**
  String get viewOccupancy;

  /// No description provided for @building.
  ///
  /// In en, this message translates to:
  /// **'Building'**
  String get building;

  /// No description provided for @noUnits.
  ///
  /// In en, this message translates to:
  /// **'No units yet. Add floors and units to start billing.'**
  String get noUnits;

  /// No description provided for @noTenant.
  ///
  /// In en, this message translates to:
  /// **'No tenant yet.'**
  String get noTenant;

  /// No description provided for @monthlyRent.
  ///
  /// In en, this message translates to:
  /// **'Monthly rent'**
  String get monthlyRent;

  /// No description provided for @addTenant.
  ///
  /// In en, this message translates to:
  /// **'Add tenant'**
  String get addTenant;

  /// No description provided for @editTenant.
  ///
  /// In en, this message translates to:
  /// **'Edit tenant'**
  String get editTenant;

  /// No description provided for @openBill.
  ///
  /// In en, this message translates to:
  /// **'Open latest bill'**
  String get openBill;

  /// No description provided for @tenantTitle.
  ///
  /// In en, this message translates to:
  /// **'Tenant · unit {unit}'**
  String tenantTitle(String unit);

  /// No description provided for @tenantName.
  ///
  /// In en, this message translates to:
  /// **'Tenant name'**
  String get tenantName;

  /// No description provided for @phoneOptional.
  ///
  /// In en, this message translates to:
  /// **'Mobile number (optional)'**
  String get phoneOptional;

  /// No description provided for @dueDay.
  ///
  /// In en, this message translates to:
  /// **'Due day of the following month'**
  String get dueDay;

  /// No description provided for @advanceHeld.
  ///
  /// In en, this message translates to:
  /// **'Advance held (optional)'**
  String get advanceHeld;

  /// No description provided for @saveTenant.
  ///
  /// In en, this message translates to:
  /// **'Save tenant'**
  String get saveTenant;

  /// No description provided for @tenantInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name, a rent above zero and a due day from 1 to 28.'**
  String get tenantInvalid;

  /// No description provided for @billingRun.
  ///
  /// In en, this message translates to:
  /// **'Billing run'**
  String get billingRun;

  /// No description provided for @previewSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} bills · {total}'**
  String previewSummary(int count, String total);

  /// No description provided for @previewHelp.
  ///
  /// In en, this message translates to:
  /// **'Check the amounts, then send. Nothing has gone out yet.'**
  String get previewHelp;

  /// No description provided for @sendBills.
  ///
  /// In en, this message translates to:
  /// **'Send bills'**
  String get sendBills;

  /// No description provided for @sentTo.
  ///
  /// In en, this message translates to:
  /// **'Sent to {count} tenants.'**
  String sentTo(int count);

  /// No description provided for @deliveryFailedNote.
  ///
  /// In en, this message translates to:
  /// **'The bills were created, but some messages could not be sent. They will be tried again.'**
  String get deliveryFailedNote;

  /// No description provided for @noPhoneFor.
  ///
  /// In en, this message translates to:
  /// **'{name} (unit {unit}) has no phone number.'**
  String noPhoneFor(String name, String unit);

  /// No description provided for @addNow.
  ///
  /// In en, this message translates to:
  /// **'Add now'**
  String get addNow;

  /// No description provided for @allSent.
  ///
  /// In en, this message translates to:
  /// **'All bills for {month} are already sent.'**
  String allSent(String month);

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @monthlyReport.
  ///
  /// In en, this message translates to:
  /// **'Monthly report'**
  String get monthlyReport;

  /// No description provided for @billed.
  ///
  /// In en, this message translates to:
  /// **'Billed'**
  String get billed;

  /// No description provided for @noBills.
  ///
  /// In en, this message translates to:
  /// **'No bills yet.'**
  String get noBills;

  /// No description provided for @addAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Add adjustment'**
  String get addAdjustment;

  /// No description provided for @adjustmentReason.
  ///
  /// In en, this message translates to:
  /// **'What is it for?'**
  String get adjustmentReason;

  /// No description provided for @adjustmentAmount.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get adjustmentAmount;

  /// No description provided for @isDiscount.
  ///
  /// In en, this message translates to:
  /// **'This is a discount'**
  String get isDiscount;

  /// No description provided for @saveAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Save adjustment'**
  String get saveAdjustment;

  /// No description provided for @adjustmentInvalid.
  ///
  /// In en, this message translates to:
  /// **'Write what it is for and an amount above zero.'**
  String get adjustmentInvalid;

  /// No description provided for @paymentDetails.
  ///
  /// In en, this message translates to:
  /// **'Payment details'**
  String get paymentDetails;

  /// No description provided for @paymentDetailsHelp.
  ///
  /// In en, this message translates to:
  /// **'Tenants pay you directly on these. RentStack never holds the money.'**
  String get paymentDetailsHelp;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @staffTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get staffTitle;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @banglaDigits.
  ///
  /// In en, this message translates to:
  /// **'Show Bangla digits'**
  String get banglaDigits;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark theme'**
  String get darkTheme;

  /// No description provided for @simulateOffline.
  ///
  /// In en, this message translates to:
  /// **'Simulate offline'**
  String get simulateOffline;

  /// No description provided for @switchRole.
  ///
  /// In en, this message translates to:
  /// **'Switch role'**
  String get switchRole;

  /// No description provided for @resetDemo.
  ///
  /// In en, this message translates to:
  /// **'Reset demo data'**
  String get resetDemo;

  /// No description provided for @resetDone.
  ///
  /// In en, this message translates to:
  /// **'Demo data reset'**
  String get resetDone;

  /// No description provided for @pinTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter your PIN'**
  String get pinTitle;

  /// No description provided for @pinHint.
  ///
  /// In en, this message translates to:
  /// **'Demo PIN: 1234'**
  String get pinHint;

  /// No description provided for @pinWrong.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Try again.'**
  String get pinWrong;

  /// No description provided for @pinDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get pinDelete;

  /// No description provided for @recordCash.
  ///
  /// In en, this message translates to:
  /// **'Record cash'**
  String get recordCash;

  /// No description provided for @reportIssue.
  ///
  /// In en, this message translates to:
  /// **'Report issue'**
  String get reportIssue;

  /// No description provided for @tasks.
  ///
  /// In en, this message translates to:
  /// **'To do'**
  String get tasks;

  /// No description provided for @collectFrom.
  ///
  /// In en, this message translates to:
  /// **'Collect from unit {unit}'**
  String collectFrom(String unit);

  /// No description provided for @nothingToDo.
  ///
  /// In en, this message translates to:
  /// **'Nothing waiting. All clear.'**
  String get nothingToDo;

  /// No description provided for @chooseBill.
  ///
  /// In en, this message translates to:
  /// **'Who paid?'**
  String get chooseBill;

  /// No description provided for @cashReceived.
  ///
  /// In en, this message translates to:
  /// **'Cash received'**
  String get cashReceived;

  /// No description provided for @cashSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the owner to confirm'**
  String get cashSent;

  /// No description provided for @nothingToCollect.
  ///
  /// In en, this message translates to:
  /// **'No unpaid bills right now.'**
  String get nothingToCollect;

  /// No description provided for @addPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addPhoto;

  /// No description provided for @photoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get photoAdded;

  /// No description provided for @whatIsWrong.
  ///
  /// In en, this message translates to:
  /// **'What is wrong?'**
  String get whatIsWrong;

  /// No description provided for @catWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get catWater;

  /// No description provided for @catElectricity.
  ///
  /// In en, this message translates to:
  /// **'Electricity'**
  String get catElectricity;

  /// No description provided for @catGas.
  ///
  /// In en, this message translates to:
  /// **'Gas'**
  String get catGas;

  /// No description provided for @catLift.
  ///
  /// In en, this message translates to:
  /// **'Lift'**
  String get catLift;

  /// No description provided for @catOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get catOther;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @sendReport.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get sendReport;

  /// No description provided for @chooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose what is wrong first.'**
  String get chooseCategory;

  /// No description provided for @issueSent.
  ///
  /// In en, this message translates to:
  /// **'Issue reported'**
  String get issueSent;

  /// No description provided for @noIssues.
  ///
  /// In en, this message translates to:
  /// **'No issues reported.'**
  String get noIssues;

  /// No description provided for @issueNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get issueNew;

  /// No description provided for @issueAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get issueAssigned;

  /// No description provided for @issueInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get issueInProgress;

  /// No description provided for @issueDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get issueDone;

  /// No description provided for @issueClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get issueClosed;

  /// No description provided for @actAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign'**
  String get actAssign;

  /// No description provided for @actStart.
  ///
  /// In en, this message translates to:
  /// **'Start work'**
  String get actStart;

  /// No description provided for @actDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get actDone;

  /// No description provided for @actClose.
  ///
  /// In en, this message translates to:
  /// **'Close issue'**
  String get actClose;

  /// No description provided for @issueTitle.
  ///
  /// In en, this message translates to:
  /// **'Issue'**
  String get issueTitle;

  /// No description provided for @issuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Issues'**
  String get issuesTitle;

  /// No description provided for @youOwe.
  ///
  /// In en, this message translates to:
  /// **'You owe'**
  String get youOwe;

  /// No description provided for @youOweNothing.
  ///
  /// In en, this message translates to:
  /// **'You owe nothing right now.'**
  String get youOweNothing;

  /// No description provided for @iHavePaid.
  ///
  /// In en, this message translates to:
  /// **'I\'ve paid'**
  String get iHavePaid;

  /// No description provided for @howToPay.
  ///
  /// In en, this message translates to:
  /// **'How to pay'**
  String get howToPay;

  /// No description provided for @yourBills.
  ///
  /// In en, this message translates to:
  /// **'Your bills'**
  String get yourBills;

  /// No description provided for @waitingNote.
  ///
  /// In en, this message translates to:
  /// **'Your payment details are with the owner. The receipt comes after they confirm.'**
  String get waitingNote;

  /// No description provided for @claimSent.
  ///
  /// In en, this message translates to:
  /// **'Sent to the owner'**
  String get claimSent;

  /// No description provided for @openIssues.
  ///
  /// In en, this message translates to:
  /// **'Your open issues'**
  String get openIssues;

  /// No description provided for @tileDue.
  ///
  /// In en, this message translates to:
  /// **'Due'**
  String get tileDue;

  /// No description provided for @tilePartial.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get tilePartial;

  /// No description provided for @tileWaiting.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get tileWaiting;

  /// No description provided for @tileOccupied.
  ///
  /// In en, this message translates to:
  /// **'Rented'**
  String get tileOccupied;

  /// No description provided for @tileLeaving.
  ///
  /// In en, this message translates to:
  /// **'Leaving'**
  String get tileLeaving;

  /// No description provided for @tileRepair.
  ///
  /// In en, this message translates to:
  /// **'Repairs'**
  String get tileRepair;

  /// No description provided for @flatsLate.
  ///
  /// In en, this message translates to:
  /// **'{count} overdue'**
  String flatsLate(Object count);

  /// No description provided for @lastReceipt.
  ///
  /// In en, this message translates to:
  /// **'Last receipt'**
  String get lastReceipt;

  /// No description provided for @exitHint.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit'**
  String get exitHint;

  /// No description provided for @discardTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discardTitle;

  /// No description provided for @discardBody.
  ///
  /// In en, this message translates to:
  /// **'What you typed will be lost.'**
  String get discardBody;

  /// No description provided for @keepEditing.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get keepEditing;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get discard;

  /// No description provided for @signInWithPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get signInWithPhone;

  /// No description provided for @signInWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get signInWithEmail;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get emailLabel;

  /// No description provided for @emailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get emailInvalid;

  /// No description provided for @sendCodeHelpEmail.
  ///
  /// In en, this message translates to:
  /// **'A 6-digit code goes to this address by email.'**
  String get sendCodeHelpEmail;

  /// No description provided for @sendCodeBlockedEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter your email address first.'**
  String get sendCodeBlockedEmail;

  /// No description provided for @codeSentTo.
  ///
  /// In en, this message translates to:
  /// **'Code sent to {target}.'**
  String codeSentTo(String target);

  /// No description provided for @codeTooSoon.
  ///
  /// In en, this message translates to:
  /// **'Too many tries. Wait a little and try again.'**
  String get codeTooSoon;

  /// No description provided for @codeWrong.
  ///
  /// In en, this message translates to:
  /// **'That code is wrong or has expired. Go back and send a new one.'**
  String get codeWrong;

  /// No description provided for @codeFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get codeFailed;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @invitationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Invitations'**
  String get invitationsTitle;

  /// No description provided for @acceptInvite.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get acceptInvite;

  /// No description provided for @noRolesYet.
  ///
  /// In en, this message translates to:
  /// **'You are not part of any building yet. Set up yours, or ask an owner to invite you with this phone number or email.'**
  String get noRolesYet;

  /// No description provided for @accountLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load your buildings. Check your connection.'**
  String get accountLoadFailed;

  /// No description provided for @inviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invitation is no longer valid.'**
  String get inviteInvalid;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @inviteMember.
  ///
  /// In en, this message translates to:
  /// **'Invite someone'**
  String get inviteMember;

  /// No description provided for @inviteHelp.
  ///
  /// In en, this message translates to:
  /// **'They join when they sign in with this phone number or email.'**
  String get inviteHelp;

  /// No description provided for @inviteSaved.
  ///
  /// In en, this message translates to:
  /// **'Invitation saved.'**
  String get inviteSaved;

  /// No description provided for @inviteSend.
  ///
  /// In en, this message translates to:
  /// **'Save invitation'**
  String get inviteSend;

  /// No description provided for @inviteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the invitation.'**
  String get inviteFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bn', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bn':
      return AppLocalizationsBn();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

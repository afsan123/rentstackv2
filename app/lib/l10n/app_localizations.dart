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
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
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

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
}

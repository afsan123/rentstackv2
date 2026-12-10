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
}

import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../domain/models.dart';
import 'theme.dart';

String _lang(BuildContext context) =>
    Localizations.localeOf(context).languageCode;

/// "5 Jan 2027" / "৫ জানু, ২০২৭"
String formatDate(BuildContext context, DateTime d) =>
    DateFormat('d MMM y', _lang(context)).format(d);

/// "December 2026" / "ডিসেম্বর ২০২৬"
String formatMonth(BuildContext context, DateTime d) =>
    DateFormat('MMMM y', _lang(context)).format(d);

String formatTime(BuildContext context, DateTime d) =>
    DateFormat('d MMM, h:mm a', _lang(context)).format(d);

String channelLabel(BuildContext context, PayChannel c) => switch (c) {
      PayChannel.bkash => context.l10n.channelBkash,
      PayChannel.nagad => context.l10n.channelNagad,
      PayChannel.rocket => context.l10n.channelRocket,
      PayChannel.bank => context.l10n.channelBank,
      PayChannel.cash => context.l10n.channelCash,
    };

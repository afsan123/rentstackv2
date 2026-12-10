import 'package:flutter/material.dart';

import '../../app/page.dart';
import '../../design/theme.dart';
import '../billing/pay_channels_list.dart';

class PaymentChannelsScreen extends StatelessWidget {
  const PaymentChannelsScreen({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: context.l10n.paymentDetails,
        children: [
          Note(context.l10n.paymentDetailsHelp),
          const PayChannelsList(),
        ],
      );
}

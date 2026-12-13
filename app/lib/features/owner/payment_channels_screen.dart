import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/page.dart';
import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../domain/models.dart';
import '../billing/pay_channels_list.dart';

class PaymentChannelsScreen extends ConsumerWidget {
  const PaymentChannelsScreen({super.key});

  Future<void> _editChannel(
    BuildContext context,
    WidgetRef ref,
    String orgId,
    Map<PayChannel, String> current,
  ) async {
    var selected = PayChannel.bkash;
    final account = TextEditingController(text: current[selected] ?? '');
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final l = ctx.l10n;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              RsSpacing.s4,
              RsSpacing.s4,
              RsSpacing.s4,
              RsSpacing.s4 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.paymentDetails, style: ctx.text.titleLarge),
                const SizedBox(height: RsSpacing.s3),
                DropdownButtonFormField<PayChannel>(
                  initialValue: selected,
                  decoration: InputDecoration(labelText: l.channel),
                  items: [
                    for (final c in const [
                      PayChannel.bkash,
                      PayChannel.nagad,
                      PayChannel.rocket,
                      PayChannel.bank,
                    ])
                      DropdownMenuItem(
                        value: c,
                        child: Text(channelLabel(ctx, c)),
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      selected = v;
                      account.text = current[v] ?? '';
                    });
                  },
                ),
                const SizedBox(height: RsSpacing.s3),
                TextField(
                  controller: account,
                  decoration: InputDecoration(labelText: l.channelAccount),
                ),
                const SizedBox(height: RsSpacing.s4),
                RsButton(
                  label: l.saveChannel,
                  variant: RsButtonVariant.primary,
                  block: true,
                  onPressed: () async {
                    final text = account.text.trim();
                    if (text.isEmpty) return;
                    await ref
                        .read(orgExtrasProvider)!
                        .savePaymentChannel(orgId, selected, text);
                    if (ctx.mounted) Navigator.of(ctx).pop(true);
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
    account.dispose();
    if (saved == true) {
      ref.invalidate(paymentChannelsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final live = ref.watch(appModeProvider) == AppMode.live;
    final org = ref.watch(activeOrgProvider);
    final channels = ref.watch(paymentChannelsProvider).value ?? const {};
    return RsPage(
      title: context.l10n.paymentDetails,
      action: live && org != null
          ? RsButton(
              label: context.l10n.editChannels,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: () => _editChannel(context, ref, org, channels),
            )
          : null,
      children: [
        Note(context.l10n.paymentDetailsHelp),
        const PayChannelsList(),
      ],
    );
  }
}

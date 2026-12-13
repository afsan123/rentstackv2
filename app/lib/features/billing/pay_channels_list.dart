import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_group.dart';

/// Where to send the money, with copy buttons.
class PayChannelsList extends ConsumerWidget {
  const PayChannelsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final channels = ref.watch(paymentChannelsProvider).value ?? const {};
    if (channels.isEmpty) return const SizedBox.shrink();
    return RsGroup(
      children: [
        for (final entry in channels.entries)
          RsRow(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        channelLabel(context, entry.key),
                        style: context.text.labelLarge,
                      ),
                      Text(entry.value, style: context.text.bodyLarge),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.copy),
                  tooltip:
                      '${context.l10n.copy} ${channelLabel(context, entry.key)}',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: entry.value));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(context.l10n.copied)),
                    );
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

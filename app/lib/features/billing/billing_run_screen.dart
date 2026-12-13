import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../core/clock.dart';
import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_card.dart';
import '../../design/widgets/rs_group.dart';
import '../../domain/repositories.dart';

/// Always a preview first, one tap to send, then a summary.
class BillingRunScreen extends ConsumerStatefulWidget {
  const BillingRunScreen({super.key});

  @override
  ConsumerState<BillingRunScreen> createState() => _BillingRunScreenState();
}

class _BillingRunScreenState extends ConsumerState<BillingRunScreen> {
  late final DateTime _month;
  late final Future<BillingPreview> _preview;
  BillingResult? _result;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    final today = ref.read(clockProvider)();
    _month = DateTime(today.year, today.month);
    _preview = ref.read(billingRepoProvider).preview(_month);
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    final result = await ref.read(billingRepoProvider).send(_month);
    if (mounted) setState(() => _result = result);
  }

  @override
  Widget build(BuildContext context) => DataView((context, data) {
        final l = context.l10n;
        final month = formatMonth(context, _month);
        final result = _result;

        if (result != null) {
          return RsPage(
            title: l.billingRun,
            context_: month,
            action: RsButton(
                label: l.done,
                variant: RsButtonVariant.primary,
                block: true,
                onPressed: () => context.go('/owner/home')),
            children: [
              Text(l.sentTo(result.sent), style: context.text.titleLarge),
              if (result.deliveryFailed) Note(l.deliveryFailedNote),
              for (final t in result.missingPhone)
                RsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.noPhoneFor(
                          t.tenantName, data.unit(t.unitId).code)),
                      RsButton(
                          label: l.addNow,
                          variant: RsButtonVariant.text,
                          onPressed: () =>
                              context.push('/tenancy/${t.unitId}')),
                    ],
                  ),
                ),
            ],
          );
        }

        return FutureBuilder<BillingPreview>(
          future: _preview,
          builder: (context, snapshot) {
            final preview = snapshot.data;
            if (preview == null) {
              return RsPage(
                  title: l.billingRun,
                  context_: month,
                  children: const [LinearProgressIndicator()]);
            }
            if (preview.lines.isEmpty) {
              return RsPage(
                  title: l.billingRun,
                  context_: month,
                  children: [Note(l.allSent(month))]);
            }
            return RsPage(
              title: l.billingRun,
              context_: month,
              action: RsButton(
                  label: l.sendBills,
                  variant: RsButtonVariant.primary,
                  block: true,
                  onPressed: _sending ? null : _send),
              children: [
                Text(
                    l.previewSummary(preview.lines.length,
                        takaLabel(context, preview.total)),
                    style: context.text.titleLarge),
                Note(l.previewHelp),
                RsGroup(children: [
                  for (final (tenancy, amount) in preview.lines)
                    RsRow(
                      child: Row(
                        children: [
                          Expanded(
                              flex: 3,
                              child: Text(
                                  '${l.unitCode(data.unit(tenancy.unitId).code)} · ${tenancy.tenantName}')),
                          const SizedBox(width: RsSpacing.s3),
                          Expanded(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, child: AmountText(amount))),
                        ],
                      ),
                    ),
                ]),
              ],
            );
          },
        );
      });
}

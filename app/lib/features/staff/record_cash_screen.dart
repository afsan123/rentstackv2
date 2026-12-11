import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/demo/demo_seed.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../../design/widgets/sync_banner.dart';
import '../billing/billing_text.dart';

class RecordCashScreen extends ConsumerStatefulWidget {
  const RecordCashScreen({super.key});

  @override
  ConsumerState<RecordCashScreen> createState() => _RecordCashScreenState();
}

class _RecordCashScreenState extends ConsumerState<RecordCashScreen> {
  String? _billId;
  final _amount = TextEditingController();
  bool _invalid = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _record() async {
    final amount = parseTaka(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _invalid = true);
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(paymentRepoProvider)
        .recordCash(_billId!, amount, demoStaffName);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.cashSent)));
    setState(() {
      _billId = null;
      _saving = false;
      _invalid = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final offline = ref.watch(settingsProvider).offline;
    final queued = ref.watch(queuedProvider).value ?? 0;
    return DataView((context, data) {
      final l = context.l10n;
      final unpaid = data.unpaid();
      final selected = unpaid.where((b) => b.id == _billId).firstOrNull;
      return RsPage(
        title: l.recordCash,
        banner: offline
            ? SyncBanner(state: SyncState.offline, count: queued)
            : null,
        action: selected == null
            ? null
            : RsButton(
                label: l.recordCash,
                icon: Icons.payments_outlined,
                variant: RsButtonVariant.primary,
                block: true,
                onPressed: _saving ? null : _record,
              ),
        children: [
          if (selected == null) ...[
            SectionLabel(l.chooseBill),
            if (unpaid.isEmpty) Note(l.nothingToCollect),
            if (unpaid.isNotEmpty)
              RsGroup(children: [
                for (final bill in unpaid)
                  billCardFor(context, data, bill, showPeriod: false,
                      onTap: () {
                    _amount.text = formatTaka(bill.owed).text.substring(2);
                    setState(() => _billId = bill.id);
                  }),
              ]),
          ] else ...[
            RsGroup(children: [billCardFor(context, data, selected)]),
            TextField(
              key: const Key('cash'),
              controller: _amount,
              style: context.text.headlineSmall,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: l.cashReceived,
                prefixText: '৳ ',
                errorText: _invalid ? l.amountInvalid : null,
              ),
            ),
            RsButton(
                label: l.back,
                variant: RsButtonVariant.text,
                onPressed: () => setState(() => _billId = null)),
          ],
        ],
      );
    });
  }
}

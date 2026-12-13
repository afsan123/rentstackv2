import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/demo/demo_seed.dart';
import '../../data/providers.dart';
import '../../data/supabase/supabase_org_extras.dart';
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
    final user = ref.read(sessionProvider).value;
    final collector = ref.read(appModeProvider) == AppMode.demo
        ? demoStaffName
        : user?.phone ?? user?.email ?? 'Staff';
    await ref
        .read(paymentRepoProvider)
        .recordCash(_billId!, amount, collector);
    if (!mounted) return;
    ref.invalidate(staffCollectibleBillsProvider);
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
    final live = ref.watch(appModeProvider) == AppMode.live;
    final staffBills = live
        ? ref.watch(staffCollectibleBillsProvider).value ?? const []
        : const <StaffCollectibleBill>[];

    return DataView((context, data) {
      final l = context.l10n;
      final unpaid = data.unpaid();
      final useStaffRpc = live && unpaid.isEmpty && staffBills.isNotEmpty;
      final selected = unpaid.where((b) => b.id == _billId).firstOrNull;
      final selectedStaff =
          staffBills.where((b) => b.billId == _billId).firstOrNull;
      final hasSelection = selected != null || selectedStaff != null;

      return RsPage(
        title: l.recordCash,
        banner: offline
            ? SyncBanner(state: SyncState.offline, count: queued)
            : null,
        action: !hasSelection
            ? null
            : RsButton(
                label: l.recordCash,
                variant: RsButtonVariant.primary,
                block: true,
                onPressed: _saving ? null : _record,
              ),
        children: [
          if (!hasSelection) ...[
            SectionLabel(l.chooseBill),
            if (unpaid.isEmpty && !useStaffRpc) Note(l.nothingToCollect),
            if (unpaid.isNotEmpty)
              RsGroup(children: [
                for (final bill in unpaid)
                  billCardFor(context, data, bill, showPeriod: false,
                      onTap: () {
                    _amount.text = formatTaka(bill.owed).text.substring(2);
                    setState(() => _billId = bill.id);
                  }),
              ]),
            if (useStaffRpc)
              RsGroup(children: [
                for (final sb in staffBills)
                  RsRow(
                    onTap: () {
                      _amount.text = formatTaka(sb.owed).text.substring(2);
                      setState(() => _billId = sb.billId);
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.unitCode(data.unit(sb.unitId).code),
                                style: context.text.titleMedium,
                              ),
                              Note(sb.tenantName),
                            ],
                          ),
                        ),
                        AmountText(sb.owed),
                      ],
                    ),
                  ),
              ]),
          ] else ...[
            if (selected != null)
              RsGroup(children: [billCardFor(context, data, selected)]),
            if (selectedStaff != null)
              RsGroup(children: [
                RsRow(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l.unitCode(data.unit(selectedStaff.unitId).code),
                              style: context.text.titleMedium,
                            ),
                            Note(selectedStaff.tenantName),
                          ],
                        ),
                      ),
                      AmountText(selectedStaff.owed),
                    ],
                  ),
                ),
              ]),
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

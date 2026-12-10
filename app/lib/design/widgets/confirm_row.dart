import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../format.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_button.dart';
import 'rs_card.dart';

/// Everything the owner needs to find the payment in their own statement.
class ConfirmRow extends StatelessWidget {
  const ConfirmRow({
    super.key,
    required this.unit,
    required this.tenant,
    required this.claim,
    required this.time,
    this.billAmount,
    required this.onConfirm,
    required this.onReject,
    this.disabledReason,
    this.primary = true,
  });

  final String unit;
  final String tenant;
  final ClaimInput claim;
  final DateTime time;

  /// Amount still owed on the bill; shows what stays due if the claim is less.
  final Poisha? billAmount;

  /// Null disables confirming (for example, while offline).
  final VoidCallback? onConfirm;
  final ValueChanged<String> onReject;
  final String? disabledReason;

  /// Only one row on a screen should use the primary style.
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final muted = context.text.bodyMedium!.copyWith(color: context.rs.inkMuted);
    final evidence = claim.trxId != null
        ? 'TrxID ${claim.trxId}'
        : '${context.l10n.paidTo}: ${claim.paidTo ?? ''}';
    final left = (billAmount ?? claim.amount) - claim.amount;
    return RsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$unit · $tenant', style: context.text.titleMedium),
          AmountText(claim.amount, size: AmountSize.title),
          Text('${channelLabel(context, claim.channel)} · $evidence',
              style: muted),
          Text(formatTime(context, time), style: muted),
          if (left > 0)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: RsSpacing.s2),
              padding: const EdgeInsets.all(RsSpacing.s2),
              decoration: BoxDecoration(
                  color: context.rs.dueSoft,
                  borderRadius: BorderRadius.circular(RsRadius.sm)),
              child: Text(
                context.l10n.partialNote(
                    takaLabel(context, billAmount!), takaLabel(context, left)),
                style:
                    context.text.bodyMedium!.copyWith(color: context.rs.due),
              ),
            ),
          const SizedBox(height: RsSpacing.s3),
          Wrap(
            spacing: RsSpacing.s3,
            runSpacing: RsSpacing.s2,
            children: [
              RsButton(
                label: context.l10n.confirmPayment,
                variant:
                    primary ? RsButtonVariant.primary : RsButtonVariant.quiet,
                onPressed: onConfirm,
                disabledReason: disabledReason,
              ),
              RsButton(
                label: context.l10n.doesntMatch,
                variant: RsButtonVariant.text,
                onPressed: () async {
                  final reason = await showModalBottomSheet<String>(
                    context: context,
                    isScrollControlled: true,
                    useRootNavigator: true,
                    builder: (_) => const _RejectSheet(),
                  );
                  if (reason != null) onReject(reason);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RejectSheet extends StatefulWidget {
  const _RejectSheet();

  @override
  State<_RejectSheet> createState() => _RejectSheetState();
}

class _RejectSheetState extends State<_RejectSheet> {
  final _reason = TextEditingController();
  bool _missing = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(RsSpacing.s4, RsSpacing.s4, RsSpacing.s4,
          RsSpacing.s4 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.rejectTitle, style: context.text.titleLarge),
          const SizedBox(height: RsSpacing.s3),
          TextField(
            key: const Key('reason'),
            controller: _reason,
            decoration: InputDecoration(
                helperText: l.rejectHelp,
                errorText: _missing ? l.rejectMissing : null),
          ),
          const SizedBox(height: RsSpacing.s3),
          RsButton(
            label: l.sendReason,
            block: true,
            onPressed: () {
              final text = _reason.text.trim();
              if (text.isEmpty) {
                setState(() => _missing = true);
              } else {
                Navigator.pop(context, text);
              }
            },
          ),
        ],
      ),
    );
  }
}

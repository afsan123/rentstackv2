import 'package:flutter/material.dart';

import '../../domain/models.dart';
import '../format.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_button.dart';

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
    final muted = context.text.bodySmall!.copyWith(color: context.rs.inkMuted);
    final evidence = claim.trxId != null
        ? 'TrxID ${claim.trxId}'
        : '${context.l10n.paidTo}: ${claim.paidTo ?? ''}';
    final left = (billAmount ?? claim.amount) - claim.amount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          RsSpacing.s4, RsSpacing.s3, RsSpacing.s4, RsSpacing.s3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 3,
                child: Wrap(
                  spacing: RsSpacing.s2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(unit, style: context.text.titleMedium),
                    Text(tenant,
                        style: context.text.bodyMedium!
                            .copyWith(color: context.rs.inkMuted)),
                  ],
                ),
              ),
              const SizedBox(width: RsSpacing.s3),
              Expanded(
                flex: 2,
                child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: AmountText(claim.amount)),
              ),
            ],
          ),
          Text(
              '${channelLabel(context, claim.channel)} · $evidence · ${formatTime(context, time)}',
              style: muted),
          if (left > 0)
            Padding(
              padding: const EdgeInsets.only(top: RsSpacing.s1),
              child: Text(
                context.l10n.partialNote(
                    takaLabel(context, billAmount!), takaLabel(context, left)),
                style:
                    context.text.labelMedium!.copyWith(color: context.rs.due),
              ),
            ),
          const SizedBox(height: RsSpacing.s2),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: RsSpacing.s2,
            runSpacing: RsSpacing.s2,
            children: [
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
              RsButton(
                label: context.l10n.confirmPayment,
                icon: Icons.check_rounded,
                variant:
                    primary ? RsButtonVariant.primary : RsButtonVariant.tonal,
                onPressed: onConfirm,
                disabledReason: disabledReason,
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

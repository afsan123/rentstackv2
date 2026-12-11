import 'package:flutter/material.dart';

import '../../core/digits.dart';
import '../../domain/models.dart';
import '../format.dart';
import '../theme.dart';
import 'amount_text.dart';
import 'rs_button.dart';

/// The "I've paid" form. It records a claim, it does not move money.
class ClaimSheet extends StatefulWidget {
  const ClaimSheet({
    super.key,
    required this.amountDue,
    required this.channels,
    required this.onSubmit,
    this.error,
  });

  final Poisha amountDue;
  final List<PayChannel> channels;
  final ValueChanged<ClaimInput> onSubmit;

  /// Error from the last submit, e.g. a duplicate TrxID.
  final String? error;

  @override
  State<ClaimSheet> createState() => _ClaimSheetState();
}

class _ClaimSheetState extends State<ClaimSheet> {
  late PayChannel _channel = widget.channels.first;
  final _trx = TextEditingController();
  final _paidTo = TextEditingController();
  late final _amount = TextEditingController(
      text: formatTaka(widget.amountDue < 0 ? 0 : widget.amountDue)
          .text
          .substring(2));
  String? _trxError;
  String? _paidToError;
  String? _amountError;

  @override
  void dispose() {
    _trx.dispose();
    _paidTo.dispose();
    _amount.dispose();
    super.dispose();
  }

  void _submit() {
    final l = context.l10n;
    final cash = _channel == PayChannel.cash;
    final trx =
        toLatinDigits(_trx.text).replaceAll(RegExp(r'\s'), '').toUpperCase();
    final paidTo = _paidTo.text.trim();
    final amount = parseTaka(_amount.text);
    setState(() {
      _trxError = !cash && trx.isEmpty ? l.trxMissing : null;
      _paidToError = cash && paidTo.isEmpty ? l.paidToMissing : null;
      _amountError = amount == null || amount <= 0 ? l.amountInvalid : null;
    });
    if (_trxError != null || _paidToError != null || _amountError != null) {
      return;
    }
    widget.onSubmit(ClaimInput(
      channel: _channel,
      amount: amount!,
      trxId: cash ? null : trx,
      paidTo: cash ? paidTo : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const gap = SizedBox(height: RsSpacing.s3);
    return Padding(
      padding: const EdgeInsets.all(RsSpacing.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.claimTitle, style: context.text.titleLarge),
          Text(l.claimIntro,
              style: context.text.bodyMedium!
                  .copyWith(color: context.rs.inkMuted)),
          gap,
          Text(l.paidWith, style: context.text.labelLarge),
          Wrap(
            spacing: RsSpacing.s2,
            children: [
              for (final c in widget.channels)
                ChoiceChip(
                  label: Text(channelLabel(context, c)),
                  selected: c == _channel,
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  onSelected: (_) => setState(() => _channel = c),
                ),
            ],
          ),
          gap,
          if (_channel == PayChannel.cash)
            TextField(
              key: const Key('paidTo'),
              controller: _paidTo,
              decoration: InputDecoration(
                  labelText: l.paidTo, errorText: _paidToError),
            )
          else
            TextField(
              key: const Key('trx'),
              controller: _trx,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              decoration: InputDecoration(
                  labelText: l.trxLabel,
                  helperText: l.trxHelp,
                  errorText: _trxError),
            ),
          gap,
          TextField(
            key: const Key('amount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
                labelText: l.amountPaid,
                prefixText: '৳ ',
                errorText: _amountError),
          ),
          gap,
          if (widget.error != null) ...[
            Text(widget.error!,
                style: context.text.labelLarge!
                    .copyWith(color: context.rs.overdue)),
            gap,
          ],
          RsButton(
              label: l.submitClaim,
              icon: Icons.check_rounded,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: _submit),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';

/// Posted bills are never edited: a correction is a new line.
class AdjustmentSheet extends ConsumerStatefulWidget {
  const AdjustmentSheet({super.key, required this.billId});

  final String billId;

  @override
  ConsumerState<AdjustmentSheet> createState() => _AdjustmentSheetState();
}

class _AdjustmentSheetState extends ConsumerState<AdjustmentSheet> {
  final _label = TextEditingController();
  final _amount = TextEditingController();
  bool _discount = false;
  bool _invalid = false;

  @override
  void dispose() {
    _label.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = parseTaka(_amount.text);
    final label = _label.text.trim();
    if (label.isEmpty || amount == null || amount <= 0) {
      setState(() => _invalid = true);
      return;
    }
    final navigator = Navigator.of(context);
    await ref
        .read(billingRepoProvider)
        .addAdjustment(widget.billId, label, _discount ? -amount : amount);
    navigator.pop();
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
          Text(l.addAdjustment, style: context.text.titleLarge),
          const SizedBox(height: RsSpacing.s3),
          TextField(
            key: const Key('adjLabel'),
            controller: _label,
            decoration: InputDecoration(labelText: l.adjustmentReason),
          ),
          const SizedBox(height: RsSpacing.s3),
          TextField(
            key: const Key('adjAmount'),
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: l.adjustmentAmount,
              prefixText: '৳ ',
              errorText: _invalid ? l.adjustmentInvalid : null,
            ),
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.isDiscount),
            value: _discount,
            onChanged: (v) => setState(() => _discount = v ?? false),
          ),
          RsButton(
              label: l.saveAdjustment,
              icon: Icons.check_rounded,
              variant: RsButtonVariant.primary,
              block: true,
              onPressed: _save),
        ],
      ),
    );
  }
}

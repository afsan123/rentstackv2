import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/claim_sheet.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';

/// Opens the "I've paid" sheet for [bill] and submits the claim.
Future<void> showClaimSheet(BuildContext context, Bill bill) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => _ClaimFlow(bill: bill),
    );

class _ClaimFlow extends ConsumerStatefulWidget {
  const _ClaimFlow({required this.bill});
  final Bill bill;

  @override
  ConsumerState<_ClaimFlow> createState() => _ClaimFlowState();
}

class _ClaimFlowState extends ConsumerState<_ClaimFlow> {
  String? _error;
  bool _sending = false;

  Future<void> _submit(ClaimInput input) async {
    if (_sending) return;
    _sending = true;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sent = context.l10n.claimSent;
    try {
      await ref.read(paymentRepoProvider).submitClaim(widget.bill.id, input);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(sent)));
    } on DuplicateTrxException {
      if (mounted) setState(() => _error = context.l10n.trxDuplicate);
    } finally {
      _sending = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final channels = ref.watch(paymentChannelsProvider).value ?? const {};
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: ClaimSheet(
          amountDue: widget.bill.owed,
          channels: [...channels.keys, PayChannel.cash],
          onSubmit: _submit,
          error: _error,
        ),
      ),
    );
  }
}

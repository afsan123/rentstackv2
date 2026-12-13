import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/demo/demo_profile.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/claim_sheet.dart';
import '../../domain/models.dart';
import '../../domain/repositories.dart';
import '../../l10n/app_localizations.dart';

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
    } on ClaimRefusedException catch (e) {
      if (mounted) setState(() => _error = _refusal(context.l10n, e.reason));
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.claimFailed);
    } finally {
      _sending = false;
    }
  }

  String _refusal(AppLocalizations l, ClaimRefusal r) => switch (r) {
        ClaimRefusal.pending => l.claimPending,
        ClaimRefusal.nothingOwed => l.claimNothingOwed,
        ClaimRefusal.exceedsOwed => l.claimExceedsOwed,
        ClaimRefusal.invalid => l.claimInvalid,
        ClaimRefusal.notFound => l.claimNotFound,
      };

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          child: ClaimSheet(
            amountDue: widget.bill.owed,
            channels: [...demoOwnerChannels.keys, PayChannel.cash],
            onSubmit: _submit,
            error: _error,
          ),
        ),
      );
}

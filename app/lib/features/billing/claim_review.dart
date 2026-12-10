import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_data.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/confirm_row.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../../domain/models.dart';

const undoWindow = Duration(seconds: 10);

/// Claims the owner has tapped Confirm on but can still take back.
/// Nothing is written until the window closes.
class PendingConfirms extends Notifier<Set<String>> {
  final _timers = <String, Timer>{};

  @override
  Set<String> build() {
    ref.onDispose(() {
      for (final t in _timers.values) {
        t.cancel();
      }
      _timers.clear();
    });
    return {};
  }

  void confirm(String claimId) {
    if (_timers.containsKey(claimId)) return;
    _timers[claimId] = Timer(undoWindow, () async {
      _timers.remove(claimId);
      // Confirming needs the server; if the network dropped, ask again.
      if (!ref.read(settingsProvider).offline) {
        await ref.read(paymentRepoProvider).confirmClaim(claimId);
      }
      state = {...state}..remove(claimId);
    });
    state = {...state, claimId};
  }

  void undo(String claimId) {
    _timers.remove(claimId)?.cancel();
    state = {...state}..remove(claimId);
  }

  /// Drops everything pending, e.g. when the demo data is reset.
  void clear() {
    for (final id in List.of(_timers.keys)) {
      undo(id);
    }
  }
}

final pendingConfirmsProvider =
    NotifierProvider<PendingConfirms, Set<String>>(PendingConfirms.new);

/// One waiting claim: confirm or reject it, with a short undo.
class ClaimReview extends ConsumerWidget {
  const ClaimReview(
      {super.key, required this.data, required this.claim, this.primary = false});

  final AppData data;
  final Claim claim;
  final bool primary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bill = data.bill(claim.billId);
    final unit = data.unitOfBill(bill);
    final pending = ref.watch(pendingConfirmsProvider).contains(claim.id);
    final offline = ref.watch(settingsProvider).offline;
    final notifier = ref.read(pendingConfirmsProvider.notifier);

    final Widget row = pending
        ? RsRow(
            key: const ValueKey('undo'),
            child: Row(
              children: [
                Expanded(child: Text(context.l10n.confirming(unit.code))),
                RsButton(
                    label: context.l10n.undo,
                    variant: RsButtonVariant.text,
                    onPressed: () => notifier.undo(claim.id)),
              ],
            ),
          )
        : ConfirmRow(
      unit: context.l10n.unitCode(unit.code),
      tenant: data.tenancyOfBill(bill).tenantName,
      claim: claim.input,
      time: claim.submittedAt,
      billAmount: bill.owed,
      primary: primary,
      onConfirm: offline
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    notifier.confirm(claim.id);
                  },
      disabledReason: offline ? context.l10n.needsInternet : null,
      onReject: (reason) =>
          ref.read(paymentRepoProvider).rejectClaim(claim.id, reason),
    );

    // Confirm turns into Undo with a short cross-fade.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(duration: duration, child: row),
    );
  }
}

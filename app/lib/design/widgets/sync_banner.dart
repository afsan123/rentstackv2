import 'package:flutter/material.dart';

import '../theme.dart';
import 'amount_text.dart';
import 'rs_button.dart';

enum SyncState { offline, failed, synced }

/// Makes queued offline work visible. Never blocks the screen.
class SyncBanner extends StatelessWidget {
  const SyncBanner({
    super.key,
    required this.state,
    this.count = 0,
    this.onRetry,
  });

  final SyncState state;
  final int count;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.rs;
    final l = context.l10n;
    final bangla = DigitScope.of(context) == DigitStyle.bangla;
    final (String text, IconData icon, Color fg, Color bg) = switch (state) {
      SyncState.offline => (
          l.syncOffline(count),
          Icons.cloud_upload_outlined,
          c.info,
          c.infoSoft
        ),
      SyncState.failed => (
          l.syncFailed(count),
          Icons.error_outline,
          c.overdue,
          c.overdueSoft
        ),
      SyncState.synced => (
          l.syncDone,
          Icons.check_circle_outline,
          c.paid,
          c.paidSoft
        ),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: bg,
        padding: const EdgeInsets.symmetric(
            horizontal: RsSpacing.s4, vertical: RsSpacing.s2),
        child: Row(
          children: [
            Icon(icon, color: fg),
            const SizedBox(width: RsSpacing.s2),
            Expanded(
              child: Text(
                bangla ? toBanglaDigits(text) : text,
                style: context.text.labelLarge!.copyWith(color: fg),
              ),
            ),
            if (state == SyncState.failed && onRetry != null)
              Flexible(
                child: RsButton(
                    label: l.retry,
                    variant: RsButtonVariant.text,
                    onPressed: onRetry),
              ),
          ],
        ),
      ),
    );
  }
}

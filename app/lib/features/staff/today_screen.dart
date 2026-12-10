import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_card.dart';
import '../../design/widgets/sync_banner.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';
import '../issues/issue_text.dart';

/// "What do I need to do in this building today?"
class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(settingsProvider).offline;
    final queued = ref.watch(queuedProvider).value ?? 0;
    return DataView((context, data) {
      final l = context.l10n;
      Widget tile(IconData icon, String label, VoidCallback onTap) => RsCard(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 72),
              child: Row(
                children: [
                  Icon(icon, size: 32, color: context.rs.evergreen),
                  const SizedBox(width: RsSpacing.s4),
                  Expanded(
                      child: Text(label, style: context.text.titleLarge)),
                ],
              ),
            ),
          );
      final issues = data.issues
          .where((i) =>
              i.state != IssueState.done && i.state != IssueState.closed)
          .toList();
      final overdue = data
          .unpaid()
          .where((b) => data.status(b) == UiStatus.overdue)
          .toList();
      return RsPage(
        title: l.tabToday,
        context_: data.buildings.firstOrNull?.name,
        banner: offline
            ? SyncBanner(state: SyncState.offline, count: queued)
            : null,
        children: [
          tile(Icons.payments_outlined, l.recordCash,
              () => context.go('/staff/record')),
          tile(Icons.add_a_photo_outlined, l.reportIssue,
              () => context.push('/report-issue')),
          SectionLabel(l.tasks),
          if (issues.isEmpty && overdue.isEmpty) Note(l.nothingToDo),
          for (final issue in issues) issueCard(context, data, issue),
          for (final bill in overdue)
            RsCard(
              onTap: () => context.go('/staff/record'),
              child: Text(l.collectFrom(data.unitOfBill(bill).code)),
            ),
        ],
      );
    });
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_group.dart';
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
      // The caretaker's two jobs, big enough to hit without looking.
      Widget action(IconData icon, String label, VoidCallback onTap) =>
          Material(
            color: context.rs.evergreenSoft,
            borderRadius: BorderRadius.circular(RsRadius.lg),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(RsRadius.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 88),
                child: Padding(
                  padding: const EdgeInsets.all(RsSpacing.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Icon(icon, size: 28, color: context.rs.evergreen),
                      const SizedBox(height: RsSpacing.s2),
                      Text(label, style: context.text.titleMedium),
                    ],
                  ),
                ),
              ),
            ),
          );
      final cash = action(
        Icons.payments_outlined,
        l.recordCash,
        () => context.go('/staff/record'),
      );
      final report = action(
        Icons.add_a_photo_outlined,
        l.reportIssue,
        () => context.push('/report-issue'),
      );
      // Large text needs the full width, so the two stack.
      final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
      final issues = data.issues
          .where(
            (i) => i.state != IssueState.done && i.state != IssueState.closed,
          )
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
          if (stacked) ...[
            cash,
            report,
          ] else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cash),
                  const SizedBox(width: RsSpacing.s3),
                  Expanded(child: report),
                ],
              ),
            ),
          SectionLabel(l.tasks),
          if (issues.isEmpty && overdue.isEmpty) Note(l.nothingToDo),
          if (issues.isNotEmpty || overdue.isNotEmpty)
            RsGroup(
              children: [
                for (final bill in overdue)
                  RsRow(
                    onTap: () => context.go('/staff/record'),
                    child: Row(
                      children: [
                        Icon(
                          Icons.payments_outlined,
                          color: context.rs.overdue,
                        ),
                        const SizedBox(width: RsSpacing.s3),
                        Expanded(
                          child: Text(
                            l.collectFrom(data.unitOfBill(bill).code),
                            style: context.text.titleMedium,
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                for (final issue in issues) issueCard(context, data, issue),
              ],
            ),
        ],
      );
    });
  }
}

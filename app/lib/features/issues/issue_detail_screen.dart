import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../domain/models.dart';
import 'issue_text.dart';

class IssueDetailScreen extends ConsumerWidget {
  const IssueDetailScreen({super.key, required this.issueId});

  final String issueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(settingsProvider).role;
    final mode = ref.watch(appModeProvider);
    return DataView((context, data) {
      final l = context.l10n;
      final issue = data.issues.where((i) => i.id == issueId).firstOrNull;
      final ownUnitId = data.activeTenancy(mode)?.unitId;
      final allowed = issue != null &&
          (role != Role.tenant || issue.unitId == ownUnitId);
      if (!allowed) {
        return RsPage(title: l.issueTitle, children: [Note(l.loadError)]);
      }
      final next = switch (issue.state) {
        IssueState.reported => (l.actAssign, IssueState.assigned),
        IssueState.assigned => (l.actStart, IssueState.inProgress),
        IssueState.inProgress => (l.actDone, IssueState.done),
        IssueState.done => (l.actClose, IssueState.closed),
        IssueState.closed => null,
      };
      return RsPage(
        title: categoryLabel(context, issue.category),
        context_: l.unitCode(data.unit(issue.unitId).code),
        action: next == null || role == Role.tenant
            ? null
            : RsButton(
                label: next.$1,
                variant: RsButtonVariant.primary,
                block: true,
                onPressed: () =>
                    ref.read(issueRepoProvider).advance(issue.id, next.$2),
              ),
        children: [
          Align(
              alignment: AlignmentDirectional.centerStart,
              child: issueChip(context, issue.state)),
          Note(formatDate(context, issue.reportedAt)),
          if (issue.photoPath != null)
            Container(
              height: 180,
              decoration: BoxDecoration(
                  color: context.rs.surfaceSunken,
                  borderRadius: BorderRadius.circular(RsRadius.lg)),
              child: Icon(Icons.image_outlined,
                  size: 48, color: context.rs.inkMuted),
            ),
          if (issue.note != null)
            Text(issue.note!, style: context.text.bodyLarge),
        ],
      );
    });
  }
}

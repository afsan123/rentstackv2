import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../design/format.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_card.dart';
import '../../design/widgets/status_chip.dart';
import '../../domain/models.dart';
import '../../domain/status.dart';

String categoryLabel(BuildContext context, IssueCategory c) => switch (c) {
      IssueCategory.water => context.l10n.catWater,
      IssueCategory.electricity => context.l10n.catElectricity,
      IssueCategory.gas => context.l10n.catGas,
      IssueCategory.lift => context.l10n.catLift,
      IssueCategory.other => context.l10n.catOther,
    };

IconData categoryIcon(IssueCategory c) => switch (c) {
      IssueCategory.water => Icons.water_drop_outlined,
      IssueCategory.electricity => Icons.bolt_outlined,
      IssueCategory.gas => Icons.local_fire_department_outlined,
      IssueCategory.lift => Icons.elevator_outlined,
      IssueCategory.other => Icons.build_outlined,
    };

Widget issueChip(BuildContext context, IssueState state) {
  final l = context.l10n;
  final (status, label) = switch (state) {
    IssueState.reported => (UiStatus.due, l.issueNew),
    IssueState.assigned => (UiStatus.info, l.issueAssigned),
    IssueState.inProgress => (UiStatus.underRepair, l.issueInProgress),
    IssueState.done => (UiStatus.confirmed, l.issueDone),
    IssueState.closed => (UiStatus.vacant, l.issueClosed),
  };
  return StatusChip(status, label: label);
}

Widget issueCard(BuildContext context, AppData data, Issue issue) => RsCard(
      onTap: () => context.push('/issue/${issue.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(categoryIcon(issue.category)),
              const SizedBox(width: RsSpacing.s2),
              Expanded(
                child: Text(
                  '${categoryLabel(context, issue.category)} · ${context.l10n.unitCode(data.unit(issue.unitId).code)}',
                  style: context.text.titleMedium,
                ),
              ),
            ],
          ),
          if (issue.note != null) Note(issue.note!),
          Note(formatDate(context, issue.reportedAt)),
          const SizedBox(height: RsSpacing.s2),
          issueChip(context, issue.state),
        ],
      ),
    );

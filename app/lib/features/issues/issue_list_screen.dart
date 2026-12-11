import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/demo/demo_seed.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import 'issue_text.dart';

class IssueListScreen extends ConsumerWidget {
  const IssueListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(settingsProvider).role;
    return DataView((context, data) {
      final l = context.l10n;
      // A tenant sees only their own unit.
      final ownUnit = role == Role.tenant
          ? data.tenancy(demoTenancyId).unitId
          : null;
      final issues = data.issues
          .where((i) => ownUnit == null || i.unitId == ownUnit)
          .toList()
        ..sort((a, b) => a.state.index != b.state.index
            ? a.state.index.compareTo(b.state.index)
            : b.reportedAt.compareTo(a.reportedAt));
      return RsPage(
        title: l.issuesTitle,
        action: RsButton(
            label: l.reportIssue,
            icon: Icons.build_outlined,
            variant: RsButtonVariant.primary,
            block: true,
            onPressed: () => context.push('/report-issue')),
        children: [
          if (issues.isEmpty) Note(l.noIssues),
          if (issues.isNotEmpty)
            RsGroup(children: [
              for (final issue in issues) issueCard(context, data, issue),
            ]),
        ],
      );
    });
  }
}

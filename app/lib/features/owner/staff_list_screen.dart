import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/page.dart';
import '../../core/phone.dart';
import '../../data/demo/demo_profile.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import 'invite_sheet.dart';

class StaffListScreen extends ConsumerWidget {
  const StaffListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final org = ref.watch(activeOrgProvider);
    final live = ref.watch(appModeProvider) == AppMode.live;
    return RsPage(
      title: context.l10n.staffTitle,
      children: [
        if (live && org != null)
          RsButton(
            label: context.l10n.inviteMember,
            variant: RsButtonVariant.primary,
            block: true,
            onPressed: () => showInviteSheet(context, org),
          ),
        RsGroup(
          children: [
            if (!live)
              for (final (name, phone) in demoStaff)
                RsRow(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: context.text.titleMedium),
                      Note(
                        '${context.l10n.roleStaff} · ${displayPhone(phone)}',
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ],
    );
  }
}

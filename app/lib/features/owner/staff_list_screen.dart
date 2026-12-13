import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/page.dart';
import '../../core/phone.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../../domain/account.dart';
import 'invite_sheet.dart';

class StaffListScreen extends ConsumerWidget {
  const StaffListScreen({super.key});

  String _roleLabel(BuildContext context, AccountRole role) => switch (role) {
        AccountRole.owner => context.l10n.roleOwner,
        AccountRole.manager => context.l10n.roleOwner,
        AccountRole.staff => context.l10n.roleStaff,
        AccountRole.tenant => context.l10n.roleTenant,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final org = ref.watch(activeOrgProvider);
    final live = ref.watch(appModeProvider) == AppMode.live;
    final members = ref.watch(orgMembersProvider).value ?? const [];
    final invites = ref.watch(orgPendingInvitesProvider).value ?? const [];
    return RsPage(
      title: context.l10n.staffTitle,
      children: [
        if (live && org != null)
          RsButton(
            label: context.l10n.inviteMember,
            variant: RsButtonVariant.primary,
            block: true,
            onPressed: () async {
              await showInviteSheet(context, org);
              ref.invalidate(orgMembersProvider);
              ref.invalidate(orgPendingInvitesProvider);
            },
          ),
        if (members.isNotEmpty)
          RsGroup(
            children: [
              for (final m in members)
                RsRow(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.displayName ??
                            (m.phone != null
                                ? displayPhone(m.phone!)
                                : m.email ?? ''),
                        style: context.text.titleMedium,
                      ),
                      Note(
                        [
                          _roleLabel(context, m.role),
                          if (m.phone != null) displayPhone(m.phone!),
                          if (m.phone == null && m.email != null) m.email!,
                        ].join(' · '),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        if (invites.isNotEmpty) ...[
          SectionLabel(context.l10n.inviteMember),
          RsGroup(
            children: [
              for (final inv in invites)
                RsRow(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        inv.phone != null
                            ? displayPhone(inv.phone!)
                            : inv.email ?? '',
                        style: context.text.titleMedium,
                      ),
                      Note(_roleLabel(context, inv.role)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/page.dart';
import '../../app/settings.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/amount_text.dart';
import '../../design/widgets/rs_button.dart';
import '../../design/widgets/rs_group.dart';
import '../billing/claim_review.dart';

/// Settings for every role; owners also get payment details and staff.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final s = ref.watch(settingsProvider);
    final set = ref.read(settingsProvider.notifier);
    Widget link(IconData icon, String label, String path) => ListTile(
          leading: Icon(icon),
          title: Text(label),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(path),
        );
    Widget toggle(String label, bool value, ValueChanged<bool> onChanged) =>
        SwitchListTile(
            title: Text(label), value: value, onChanged: onChanged);

    return RsPage(
      title: l.tabMore,
      children: [
        if (s.role == Role.owner)
          RsGroup(children: [
            link(Icons.account_balance_wallet_outlined, l.paymentDetails,
                '/channels'),
            link(Icons.group_outlined, l.staffTitle, '/staff-list'),
            link(Icons.build_outlined, l.issuesTitle, '/issues'),
            link(Icons.add_business_outlined, l.setupBuilding, '/onboarding'),
          ]),
        SectionLabel(l.language),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bn', label: Text('বাংলা')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {s.locale.languageCode},
          onSelectionChanged: (v) => set.setLanguage(v.first),
        ),
          RsGroup(children: [
            toggle(l.banglaDigits, s.digits == DigitStyle.bangla,
                set.setBanglaDigits),
            toggle(l.darkTheme, s.theme == ThemeMode.dark,
                (v) => set.setTheme(v ? ThemeMode.dark : ThemeMode.light)),
            if (ref.watch(appModeProvider) != AppMode.live)
              toggle(l.simulateOffline, s.offline, set.setOffline),
          ]),
        RsButton(
            label: l.switchRole,
            block: true,
            onPressed: () => context.push('/role?switch=1')),
        if (ref.watch(appModeProvider) == AppMode.live)
          RsButton(
            label: l.signOut,
            variant: RsButtonVariant.text,
            onPressed: () {
              ref.read(activeOrgProvider.notifier).set(null);
              ref.read(authRepoProvider).signOut();
            },
          )
        else
          RsButton(
          label: l.resetDemo,
          variant: RsButtonVariant.text,
          onPressed: () {
            ref.read(pendingConfirmsProvider.notifier).clear();
            ref.read(demoStoreProvider).reset();
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(l.resetDone)));
          },
        ),
      ],
    );
  }
}

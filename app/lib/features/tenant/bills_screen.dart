import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_data.dart';
import '../../app/page.dart';
import '../../data/providers.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_group.dart';
import '../billing/billing_text.dart';

class TenantBillsScreen extends ConsumerWidget {
  const TenantBillsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(appModeProvider);
    return DataView((context, data) {
      final tenancy = data.activeTenancy(mode);
      final bills = tenancy == null ? const [] : data.billsOf(tenancy.id);
      return RsPage(
        title: context.l10n.tabBills,
        children: [
          if (bills.isEmpty) Note(context.l10n.noBills),
          if (bills.isNotEmpty)
            RsGroup(children: [
              for (final bill in bills)
                billCardFor(context, data, bill,
                    showTenant: false,
                    onTap: () => context.push('/bill/${bill.id}')),
            ]),
        ],
      );
    });
  }
}

import 'package:flutter/material.dart';

import '../../app/page.dart';
import '../../core/phone.dart';
import '../../data/demo/demo_profile.dart';
import '../../design/theme.dart';
import '../../design/widgets/rs_group.dart';

class StaffListScreen extends StatelessWidget {
  const StaffListScreen({super.key});

  @override
  Widget build(BuildContext context) => RsPage(
        title: context.l10n.staffTitle,
        children: [
          RsGroup(children: [
            for (final (name, phone) in demoStaff)
              RsRow(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: context.text.titleMedium),
                    Note('${context.l10n.roleStaff} · ${displayPhone(phone)}'),
                  ],
                ),
              ),
          ]),
        ],
      );
}

import 'package:flutter/material.dart';

import 'rs_group.dart';

/// A single block on its own. For lists, use [RsGroup] with [RsRow]s.
class RsCard extends StatelessWidget {
  const RsCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) =>
      RsGroup(children: [RsRow(onTap: onTap, child: child)]);
}

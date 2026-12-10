import 'package:flutter/material.dart';

import '../theme.dart';

/// Flat surface with a hairline border; tappable when [onTap] is given.
class RsCard extends StatelessWidget {
  const RsCard({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.rs.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: context.rs.line),
        borderRadius: BorderRadius.circular(RsRadius.md),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RsSpacing.s4),
          child: SizedBox(width: double.infinity, child: child),
        ),
      ),
    );
  }
}

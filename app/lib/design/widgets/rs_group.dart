import 'package:flutter/material.dart';

import '../theme.dart';

/// Rows that belong together share one quiet block, split by hairlines.
/// Use this instead of a card per item.
class RsGroup extends StatelessWidget {
  const RsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: context.rs.surfaceSunken,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(RsRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0)
                const Divider(indent: RsSpacing.s4, endIndent: RsSpacing.s4),
              child,
            ],
          ],
        ),
      );
}

/// A tappable row inside an [RsGroup].
class RsRow extends StatelessWidget {
  const RsRow({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: RsSpacing.s4, vertical: RsSpacing.s3),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [child],
            ),
          ),
        ),
      );
}

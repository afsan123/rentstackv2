import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'building_mark.dart';

const _expanded = 88.0;
const _collapsed = 56.0;
const _leading = 48.0;

/// A large title that shrinks to a slim, centred bar as the page scrolls.
class RsHeader extends SliverPersistentHeaderDelegate {
  RsHeader({
    required this.title,
    this.subtitle,
    required this.topInset,
    required this.textScale,
    required this.canGoBack,
    this.gutter = 0,
  });

  /// Empty space each side on wide screens, so the header lines up with the column.
  final double gutter;

  final String title;
  final String? subtitle;

  /// Height of the status bar.
  final double topInset;

  /// Already capped: the header grows with large text, but only so far.
  final double textScale;
  final bool canGoBack;

  static const maxTextScale = 1.34;

  @override
  double get maxExtent => topInset + _expanded * textScale;

  @override
  double get minExtent => topInset + _collapsed * textScale;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    // The Builder reads the theme itself: a sliver header is not rebuilt
    // when only the theme changes.
    return Builder(
      builder: (context) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Material(
            color: context.rs.paper,
            child: Padding(
              padding: EdgeInsets.only(top: topInset),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: maxTextScale,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: gutter),
                  child: RsHeaderBar(
                    title: title,
                    subtitle: subtitle,
                    canGoBack: canGoBack,
                    t: t,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  bool shouldRebuild(RsHeader old) =>
      old.title != title ||
      old.subtitle != subtitle ||
      old.topInset != topInset ||
      old.textScale != textScale ||
      old.canGoBack != canGoBack ||
      old.gutter != gutter;
}

/// The header's content at a point between large (t = 0) and slim (t = 1).
class RsHeaderBar extends StatelessWidget {
  const RsHeaderBar({
    super.key,
    required this.title,
    this.subtitle,
    required this.canGoBack,
    required this.t,
  });

  final String title;
  final String? subtitle;
  final bool canGoBack;
  final double t;

  @override
  Widget build(BuildContext context) {
    const side = _leading + RsSpacing.s3;
    // A tab screen shows the badge, which fades as the title centres.
    // A pushed screen keeps its back button.
    final leading = canGoBack
        ? BackButton(
            style: IconButton.styleFrom(
              backgroundColor: context.rs.surfaceSunken,
              foregroundColor: context.rs.ink,
              fixedSize: const Size.square(_leading),
            ),
          )
        : Opacity(
            opacity: (1 - t * 2).clamp(0.0, 1.0),
            child: Container(
              width: _leading,
              height: _leading,
              padding: const EdgeInsets.all(RsSpacing.s2 + 2),
              decoration: BoxDecoration(
                color: context.rs.evergreenSoft,
                borderRadius: BorderRadius.circular(RsRadius.md),
              ),
              child: const FittedBox(child: BuildingMark()),
            ),
          );
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: context.rs.line.withValues(alpha: t)),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: RsSpacing.s4),
        child: Stack(
          children: [
            Align(alignment: AlignmentDirectional.centerStart, child: leading),
            Padding(
              padding: EdgeInsetsDirectional.only(
                start: side,
                end: lerpDouble(0, side, t)!,
              ),
              child: Align(
                alignment: AlignmentDirectional(lerpDouble(-1, 0, t)!, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle.lerp(
                        context.text.headlineSmall,
                        context.text.titleMedium,
                        t,
                      ),
                    ),
                    if (subtitle != null)
                      ClipRect(
                        child: Align(
                          alignment: AlignmentDirectional.topStart,
                          widthFactor: 1,
                          heightFactor: 1 - t,
                          child: Opacity(
                            opacity: 1 - t,
                            child: Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.bodyMedium!.copyWith(
                                color: context.rs.inkMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

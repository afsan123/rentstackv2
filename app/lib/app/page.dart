import 'package:flutter/material.dart';

import '../design/theme.dart';
import '../design/widgets/rs_column.dart';
import '../design/widgets/rs_header.dart';

/// Standard screen: shrinking header, one scrolling column, and at most one
/// sticky primary action in the thumb zone.
class RsPage extends StatelessWidget {
  const RsPage({
    super.key,
    required this.title,
    this.context_,
    required this.children,
    this.action,
    this.banner,
  });

  final String title;

  /// Small line under the title, e.g. the period or the active building.
  final String? context_;
  final List<Widget> children;
  final Widget? action;
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    // Room for the floating dock. With a sticky action, that bar takes it.
    final bottomInset = action == null
        ? MediaQuery.paddingOf(context).bottom
        : 0.0;
    final gutter = RsColumn.gutter(context);
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: RsHeader(
              title: title,
              subtitle: context_,
              topInset: MediaQuery.paddingOf(context).top,
              textScale:
                  MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: RsHeader.maxTextScale)
                      .scale(100) /
                  100,
              canGoBack:
                  ModalRoute.of(context)?.impliesAppBarDismissal ?? false,
              gutter: gutter,
            ),
          ),
          if (banner != null)
            PinnedHeaderSliver(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                child: banner,
              ),
            ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              RsSpacing.s4 + gutter,
              RsSpacing.s2,
              RsSpacing.s4 + gutter,
              RsSpacing.s6 + bottomInset,
            ),
            sliver: SliverList.separated(
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(height: RsSpacing.s3),
              itemBuilder: (_, i) => children[i],
            ),
          ),
        ],
      ),
      bottomNavigationBar: action == null
          ? null
          : Material(
              color: context.rs.paper,
              child: SafeArea(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    RsSpacing.s4 + gutter,
                    RsSpacing.s2,
                    RsSpacing.s4 + gutter,
                    RsSpacing.s3,
                  ),
                  child: action,
                ),
              ),
            ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      RsSpacing.s1,
      RsSpacing.s4,
      RsSpacing.s1,
      0,
    ),
    child: Text(text, style: context.text.titleMedium),
  );
}

/// Muted explanatory line.
class Note extends StatelessWidget {
  const Note(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: context.text.bodyMedium!.copyWith(color: context.rs.inkMuted),
  );
}

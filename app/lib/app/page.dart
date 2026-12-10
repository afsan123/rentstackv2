import 'package:flutter/material.dart';

import '../design/theme.dart';

/// Standard screen: app bar, one scrolling column, and at most one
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
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            if (context_ != null)
              Text(context_!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyMedium!
                      .copyWith(color: context.rs.inkMuted)),
          ],
        ),
      ),
      body: Column(
        children: [
          ?banner,
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                  RsSpacing.s4, RsSpacing.s2, RsSpacing.s4, RsSpacing.s6),
              itemCount: children.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: RsSpacing.s3),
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
                  padding: const EdgeInsets.fromLTRB(
                      RsSpacing.s4, RsSpacing.s2, RsSpacing.s4, RsSpacing.s3),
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
            RsSpacing.s1, RsSpacing.s4, RsSpacing.s1, 0),
        child: Text(text, style: context.text.titleMedium),
      );
}

/// Muted explanatory line.
class Note extends StatelessWidget {
  const Note(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: context.text.bodyMedium!.copyWith(color: context.rs.inkMuted));
}

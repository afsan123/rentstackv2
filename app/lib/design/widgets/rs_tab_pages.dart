import 'package:flutter/material.dart';

/// The pages behind the bottom bar. Every tab keeps its state, as in an
/// indexed stack, but switching crossfades with a small slide in the
/// direction of travel instead of swapping instantly.
class RsTabPages extends StatefulWidget {
  const RsTabPages({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  static const duration = Duration(milliseconds: 240);

  /// How far a page drifts, in logical pixels. Small on purpose: it should
  /// read as smooth, not as a carousel.
  static const distance = 24.0;

  @override
  State<RsTabPages> createState() => _RsTabPagesState();
}

class _RsTabPagesState extends State<RsTabPages>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: RsTabPages.duration,
    value: 1,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  late int _from = widget.index;

  @override
  void didUpdateWidget(RsTabPages old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _from = old.index;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl ? -1.0 : 1.0;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        final t = _t.value;
        // +1 moving to a later tab, -1 to an earlier one.
        final travel = (widget.index >= _from ? 1.0 : -1.0) * rtl;
        return Stack(
          fit: StackFit.expand,
          children: [
            for (final (i, child) in widget.children.indexed)
              _page(
                i,
                child,
                incoming: i == widget.index,
                outgoing: i == _from && i != widget.index && t < 1,
                t: t,
                travel: travel,
              ),
          ],
        );
      },
    );
  }

  Widget _page(
    int i,
    Widget child, {
    required bool incoming,
    required bool outgoing,
    required double t,
    required double travel,
  }) {
    final visible = incoming || outgoing;
    final opacity = incoming ? t : 1 - t;
    final dx = incoming
        ? (1 - t) * travel * RsTabPages.distance
        : -t * travel * RsTabPages.distance;
    // Hidden pages stay mounted (so they keep scroll and data) but are not
    // drawn, tick no animations and take no taps.
    return Offstage(
      key: Key('tab-page-$i'),
      offstage: !visible,
      child: TickerMode(
        enabled: visible,
        child: IgnorePointer(
          key: Key('tab-ignore-$i'),
          ignoring: !incoming,
          child: ExcludeSemantics(
            excluding: !incoming,
            child: RepaintBoundary(
              child: Opacity(
                key: Key('tab-fade-$i'),
                opacity: visible ? opacity.clamp(0.0, 1.0) : 0,
                child: Transform.translate(
                  key: Key('tab-slide-$i'),
                  offset: Offset(visible ? dx : 0, 0),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

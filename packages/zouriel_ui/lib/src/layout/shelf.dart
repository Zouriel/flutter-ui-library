import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../button/button.dart';
import '../core/icon.dart';
import '../core/interactive.dart';
import '../core/link_scope.dart';
import '../theme/theme.dart';

/// `ui-shelf` (0.149.0): a titled row that scrolls sideways. Each of [children] is one item,
/// [itemWidth] wide. Touch scrolls it; on desktops and the web with a mouse, arrows show only where
/// there is somewhere to go. It settles on an item's start.
///
/// The "See all" link shows with an [href] (followed through [UiLinkScope]) or an [onSeeAll].
class UiShelf extends StatefulWidget {
  const UiShelf({super.key, required this.heading, required this.children, this.description, this.href, this.linkLabel, this.itemWidth = 168, this.label, this.onSeeAll});

  final String heading;
  final String? description;
  final String? href;

  /// The link's words; default "See all".
  final String? linkLabel;
  final double itemWidth;

  /// Names the scrolling row, if [heading] is not enough.
  final String? label;
  final List<Widget> children;
  final VoidCallback? onSeeAll;

  @override
  State<UiShelf> createState() => _UiShelfState();
}

class _UiShelfState extends State<UiShelf> {
  final ScrollController _scroll = ScrollController();
  bool _back = false, _forward = false;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  bool _look(ScrollMetrics m) {
    final back = m.pixels > m.minScrollExtent + 1, forward = m.pixels < m.maxScrollExtent - 1;
    if (back != _back || forward != _forward) {
      // Metrics arrive during layout.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _back = back;
          _forward = forward;
        });
      });
    }
    return false;
  }

  void _page(int direction) {
    final p = _scroll.position;
    final to = (p.pixels + direction * math.max(widget.itemWidth, p.viewportDimension * 0.8)).clamp(p.minScrollExtent, p.maxScrollExtent);
    if (context.uiAnimate) {
      _scroll.animateTo(to, duration: context.ui.motionSlow, curve: context.ui.easeStandard);
    } else {
      _scroll.jumpTo(to);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final text = context.uiText;
    final strings = context.uiStrings;
    final url = widget.href;
    final scope = UiLinkScope.maybeOf(context);
    final VoidCallback? seeAll = url != null && scope != null ? () => scope.navigate(url) : widget.onSeeAll;
    final mouse = !uiTouchPlatform(context);
    const inset = 4.0; // room for a lifted cover and its focus ring

    Widget arrow(int direction) => PositionedDirectional(
          top: 0,
          bottom: 0,
          start: direction < 0 ? inset : null,
          end: direction > 0 ? inset : null,
          child: Center(
            child: UiIconButton(
              variant: UiButtonVariant.secondary,
              round: true,
              label: direction < 0 ? strings.shelfBack : strings.shelfForward,
              icon: UiIcon(direction < 0 ? HugeIcons.strokeRoundedArrowLeft01 : HugeIcons.strokeRoundedArrowRight01, matchTextDirection: true),
              onPressed: () => _page(direction),
            ),
          ),
        );

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: inset),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: t.space3, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
              Semantics(header: true, headingLevel: 2, child: Text(widget.heading, style: text.h3)),
              if (widget.description != null) Text(widget.description!, style: text.caption),
            ]),
          ),
          if (url != null || widget.onSeeAll != null)
            UiInteractive(
              onTap: seeAll,
              button: url == null,
              link: url != null,
              linkUrl: url == null ? null : Uri.tryParse(url),
              pressScale: false,
              builder: (context, s) => DecoratedBox(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(t.radiusXs), boxShadow: s.focused ? t.focusRing : null),
                child: Text(widget.linkLabel ?? strings.shelfSeeAll,
                    style: text.label.copyWith(color: t.primary, decoration: s.hovered ? TextDecoration.underline : null, decorationColor: t.primary)),
              ),
            ),
        ]),
      ),
      Stack(children: [
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: widget.label ?? widget.heading,
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (n) => _look(n.metrics),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) => _look(n.metrics),
              child: SingleChildScrollView(
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                physics: _ItemSnap(widget.itemWidth + t.space3),
                padding: const EdgeInsets.all(inset),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space3, children: [
                  for (final child in widget.children) SizedBox(width: widget.itemWidth, child: child),
                ]),
              ),
            ),
          ),
        ),
        // Start and end follow the reading direction, and so does the row.
        if (mouse && _back) arrow(-1),
        if (mouse && _forward) arrow(1),
      ]),
    ]);
  }
}

/// Lets a fling run, then settles on the nearest item's start (the web's proximity snap).
class _ItemSnap extends ScrollPhysics {
  const _ItemSnap(this.extent, {super.parent});

  final double extent;

  @override
  _ItemSnap applyTo(ScrollPhysics? ancestor) => _ItemSnap(extent, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final free = super.createBallisticSimulation(position, velocity);
    if (position.outOfRange) return free;
    final end = free?.x(double.infinity) ?? position.pixels;
    final to = ((end / extent).round() * extent).clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
    // The end of the row is a resting place too, so the last item can show in full.
    if (end >= position.maxScrollExtent - 1 || (to - position.pixels).abs() < toleranceFor(position).distance) return free;
    return ScrollSpringSimulation(spring, position.pixels, to, velocity, tolerance: toleranceFor(position));
  }
}

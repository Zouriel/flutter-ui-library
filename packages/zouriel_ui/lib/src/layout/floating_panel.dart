import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../button/button.dart';
import '../core/icon.dart';
import '../core/interactive.dart';
import '../core/types.dart';
import '../theme/glass_sheet.dart';
import '../theme/glass_rim.dart';
import '../theme/theme.dart';
import 'splitter.dart';

/// Which edge of its Stack a [UiFloatingPanel] floats over.
enum UiFloatingPanelPlacement { bottom, top, left, right }

/// `ui-floating-panel`: a raised surface floating over the bottom (or top) of a [Stack]: the
/// details card over a map. Put it in the Stack directly (it is a [Positioned]).
///
/// Non-modal: it takes no focus and only its own box takes touches, so what's around it stays
/// usable and draggable. It sits 16px in from the edges plus the device's safe-area insets (the
/// MediaQuery padding), up to [maxWidth] wide and centred, so it fits a 390px phone with a 16px
/// gutter. With [semanticLabel] it is a named container for screen readers.
///
/// [onCoverChanged] reports how much of the Stack's edge it covers, in px (its gutter, the safe
/// area and its height), whenever that changes: feed it to a map's `viewInsets` so the map centres
/// below a status card at the top.
///
/// [insetEnd] (0.44.0) keeps that many px free at its inline end (the right; the left in RTL), on
/// top of the gutter, so a top-end button such as an SOS [UiFab] never overlaps the card.
///
/// [glass] (0.41.2) is the same see-through surface as [UiBottomSheet.glass], with the same
/// [glassStrength] (0.41.3): clear (the default) lets a map in the theme's brightness plainly show
/// through, frosted stays AA over anything (see [uiGlassSheetFilter]); solid under the platform's
/// high-contrast setting ([uiGlassSheetSolid]).
///
/// As an editor's panel over a canvas (0.132.0): [placement] also takes left and right; [heading] gives it a header, with a close
/// button ([onClose]), a fold ([collapsible]) and [actions], or [title] in place of the words; the content scrolls under it,
/// above an optional [footer]. [resizable] puts a handle on the edge that faces the canvas and [size] is what it sets. [stretch] fills
/// the edge it is on; [insets] keeps room for what else is there. [size] and [collapsed] are yours to store; left null,
/// the panel keeps its own until it goes.
class UiFloatingPanel extends StatefulWidget {
  const UiFloatingPanel({
    super.key,
    required this.child,
    this.placement = UiFloatingPanelPlacement.bottom,
    this.semanticLabel,
    this.maxWidth = 480,
    this.glass,
    this.glassStrength = UiGlassStrength.clear,
    this.radius,
    this.onCoverChanged,
    this.insetEnd = 0,
    this.heading,
    this.title,
    this.actions = const [],
    this.footer,
    this.onClose,
    this.collapsible = false,
    this.collapsed,
    this.onCollapsedChanged,
    this.resizable = false,
    this.size,
    this.onSizeChanged,
    this.onResizeEnd,
    this.minSize = 200,
    this.maxSize = 640,
    this.margin,
    this.insets = EdgeInsets.zero,
    this.stretch = false,
    this.flush = false,
    this.scrollable = true,
  });

  /// A header with this title, which also names the panel (0.132.0).
  final String? heading;

  /// Shown in the header instead of [heading]'s words: a picker, tabs (0.132.0).
  final Widget? title;

  /// Buttons of your own in the header, before the fold and close buttons (0.132.0).
  final List<Widget> actions;

  /// Stays under the content, which scrolls above it (0.132.0).
  final Widget? footer;

  /// Shows a close button in the header; hide the panel when it is called (0.132.0).
  final VoidCallback? onClose;

  /// A button in the header that folds the panel to its header (0.132.0).
  final bool collapsible;
  final bool? collapsed;
  final ValueChanged<bool>? onCollapsedChanged;

  /// A handle on the edge that faces the content, for the pointer and the arrow keys (0.132.0).
  final bool resizable;

  /// Its width at a side, its height at the top or bottom; null: as it comes, 300 at a side (0.132.0).
  final double? size;
  final ValueChanged<double>? onSizeChanged;

  /// Once, when a resize ends: the size to remember.
  final ValueChanged<double>? onResizeEnd;
  final double minSize, maxSize;

  /// Px between it and the Stack's edges; null: 16 (0.132.0).
  final double? margin;

  /// Px kept free inside the Stack's edges on top of the margin: a top bar, a rail, another panel (0.132.0).
  final EdgeInsets insets;

  /// As long as the edge it is on: the full height at a side, the full width at the top or bottom (0.132.0).
  final bool stretch;

  /// Content edge to edge, for [UiPanelSection]s and lists that have their own padding (0.132.0).
  final bool flush;

  /// The panel scrolls its content. False for content that scrolls itself (a [ListView]), which then has to be given a
  /// height: [stretch] at a side, or a [size].
  final bool scrollable;

  /// Px kept free at the inline end, beside the gutter (0.44.0); mirrored in RTL.
  final double insetEnd;

  /// Px of the Stack's edge (per [placement]) it covers: gutter, safe area and its height, or its width at a side.
  final ValueChanged<double>? onCoverChanged;

  final Widget child;
  final UiFloatingPanelPlacement placement;
  final String? semanticLabel;
  final double maxWidth;

  /// See-through surface over a map, as [UiBottomSheet.glass]. Defaults to [UiConfig.glass].
  final bool? glass;

  /// How see-through [glass] is (0.41.3), as [UiBottomSheet.glassStrength].
  final UiGlassStrength glassStrength;
  final bool? radius;

  bool get _side => placement == UiFloatingPanelPlacement.left || placement == UiFloatingPanelPlacement.right;
  bool get _header => heading != null || title != null || onClose != null || collapsible || actions.isNotEmpty;

  /// Laid out as an editor's panel rather than as a plain card.
  bool get _framed => _header || resizable || _side || footer != null;

  @override
  State<UiFloatingPanel> createState() => _UiFloatingPanelState();
}

class _UiFloatingPanelState extends State<UiFloatingPanel> {
  final ScrollController _scroll = ScrollController();
  bool _collapsed = false;
  double? _size;

  /// As laid out, for a resize that starts before a size is set.
  double _natural = 240;
  double? _covered;

  bool get _folded => widget.collapsible && (widget.collapsed ?? _collapsed);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _fold() {
    final next = !_folded;
    if (widget.collapsed == null) setState(() => _collapsed = next);
    widget.onCollapsedChanged?.call(next);
  }

  void _resize(double v) {
    if (widget.size == null) setState(() => _size = v);
    widget.onSizeChanged?.call(v);
  }

  void _cover(double extent, double gap) {
    if (!_folded) _natural = extent;
    final cover = extent + gap;
    if (cover == _covered) return;
    _covered = cover;
    widget.onCoverChanged?.call(cover);
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final theme = context.uiTheme;
    final t = theme.tokens;
    final pad = MediaQuery.paddingOf(context) + w.insets;
    final gutter = w.margin ?? t.space4;
    final isGlass = (w.glass ?? theme.config.glass) && !uiGlassSheetSolid(context);
    final r = (w.radius ?? theme.config.radius) ? t.radiusLg : 0.0;
    final side = w._side;
    final framed = w._framed;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final end = math.max(0.0, w.insetEnd);
    final shadow = framed ? t.shadow2 : t.shadow3;
    final content = DefaultTextStyle.merge(style: TextStyle(color: t.text), child: framed ? _frame(context) : Padding(padding: EdgeInsets.all(t.space4), child: w.child));
    Widget surface = DecoratedBox(
      decoration: BoxDecoration(
        color: isGlass ? uiGlassSheetTint(t, strength: w.glassStrength) : t.surfaceRaised,
        border: Border.all(color: isGlass ? t.glassBorder : t.border),
        borderRadius: BorderRadius.circular(r),
        // Glass: the shadow goes around it (UiOutsetShadow below), not under the see-through fill.
        boxShadow: isGlass ? null : shadow,
      ),
      child: framed ? Padding(padding: const EdgeInsets.all(1), child: ClipRRect(borderRadius: BorderRadius.circular(math.max(0, r - 1)), child: content)) : content,
    );
    if (isGlass) {
      surface = UiGlassRim(borderRadius: BorderRadius.circular(r), child: surface);
      surface = UiOutsetShadow(
        shadows: shadow,
        borderRadius: BorderRadius.circular(r),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(r),
          child: BackdropFilter(filter: uiGlassSheetFilter(t, strength: w.glassStrength), child: surface),
        ),
      );
    }
    Widget panel = Semantics(container: true, explicitChildNodes: true, label: w.semanticLabel ?? w.heading, child: surface);
    final away = switch (w.placement) {
      UiFloatingPanelPlacement.top => const Offset(0, -8),
      UiFloatingPanelPlacement.bottom => const Offset(0, 8),
      UiFloatingPanelPlacement.left => const Offset(-8, 0),
      UiFloatingPanelPlacement.right => const Offset(8, 0),
    };
    if (context.uiAnimate) {
      panel = TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: t.motionBase,
        curve: t.easeDecelerate,
        builder: (context, v, child) => Opacity(opacity: v, child: Transform.translate(offset: away * (1 - v), child: child)),
        child: panel,
      );
    }
    final top = w.placement == UiFloatingPanelPlacement.top;
    final gap = gutter +
        switch (w.placement) {
          UiFloatingPanelPlacement.top => pad.top,
          UiFloatingPanelPlacement.bottom => pad.bottom,
          UiFloatingPanelPlacement.left => pad.left,
          UiFloatingPanelPlacement.right => pad.right,
        };
    panel = _ExtentReporter(axis: side ? Axis.horizontal : Axis.vertical, onExtent: (v) => _cover(v, gap), child: panel);

    if (!framed) {
      return Positioned(
        left: gutter + pad.left + (rtl ? end : 0),
        right: gutter + pad.right + (rtl ? 0 : end),
        top: top ? gutter + pad.top : null,
        bottom: top ? null : gutter + pad.bottom,
        child: Align(
          alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
          heightFactor: 1,
          // As wide as there is room for, up to maxWidth.
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: w.stretch ? double.infinity : math.max(0, w.maxWidth)),
            child: SizedBox(width: double.infinity, child: panel),
          ),
        ),
      );
    }
    return Positioned.fill(
      child: LayoutBuilder(builder: (context, box) {
        final insets = EdgeInsets.fromLTRB(
          gutter + pad.left + (rtl ? end : 0),
          gutter + pad.top,
          gutter + pad.right + (rtl ? 0 : end),
          gutter + pad.bottom,
        );
        final room = Size(math.max(0, box.maxWidth - insets.horizontal), math.max(0, box.maxHeight - insets.vertical));
        // The largest it can be: never more than the Stack has room for.
        final limit = math.min(side ? room.width : room.height, math.max(w.minSize, w.maxSize));
        final least = math.min(w.minSize, limit);
        final set = w.size ?? _size;
        final size = set?.clamp(least, limit).toDouble();
        final double width, maxHeight;
        double? height;
        if (side) {
          width = size ?? math.min(300, room.width);
          maxHeight = room.height;
          if (w.stretch && !_folded) height = room.height;
        } else {
          width = w.stretch ? room.width : math.min(math.max(0, w.maxWidth), room.width);
          maxHeight = room.height;
          if (size != null && !_folded) height = size;
        }
        final edge = switch (w.placement) {
          UiFloatingPanelPlacement.left => UiResizeEdge.right,
          UiFloatingPanelPlacement.right => UiResizeEdge.left,
          UiFloatingPanelPlacement.top => UiResizeEdge.bottom,
          UiFloatingPanelPlacement.bottom => UiResizeEdge.top,
        };
        final grip = w.resizable && !_folded;
        // The handle straddles the edge; under a finger most of its 48px lies outside, off the content.
        final thick = uiTouchPlatform(context) ? uiMinTouchTarget : 8.0;
        final inside = uiTouchPlatform(context) ? t.space4 : 4.0;
        final out = grip ? thick - inside : 0.0;
        final reach = EdgeInsets.only(
          left: edge == UiResizeEdge.left ? out : 0,
          right: edge == UiResizeEdge.right ? out : 0,
          top: edge == UiResizeEdge.top ? out : 0,
          bottom: edge == UiResizeEdge.bottom ? out : 0,
        );
        return Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: w.placement == UiFloatingPanelPlacement.right ? null : (side ? insets.left : insets.left + (room.width - width) / 2) - reach.left,
            right: w.placement == UiFloatingPanelPlacement.right ? insets.right - reach.right : null,
            top: w.placement == UiFloatingPanelPlacement.bottom ? null : insets.top - reach.top,
            bottom: w.placement == UiFloatingPanelPlacement.bottom ? insets.bottom - reach.bottom : null,
            child: Stack(children: [
              Padding(
                padding: reach,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  child: SizedBox(width: width, height: height, child: panel),
                ),
              ),
              if (grip)
                Positioned(
                  left: edge == UiResizeEdge.right ? null : 0,
                  right: edge == UiResizeEdge.left ? null : 0,
                  top: edge == UiResizeEdge.bottom ? null : 0,
                  bottom: edge == UiResizeEdge.top ? null : 0,
                  child: _Grip(
                    child: UiResizeHandle(
                      edge: edge,
                      size: size ?? (side ? width : _natural),
                      min: least,
                      max: limit,
                      onChanged: _resize,
                      onResizeEnd: w.onResizeEnd,
                    ),
                  ),
                ),
            ]),
          ),
        ]);
      }),
    );
  }

  /// A header that stays, the content scrolling under it, and a footer.
  Widget _frame(BuildContext context) {
    final w = widget;
    final t = context.ui;
    final strings = context.uiStrings;
    final padding = w.flush ? EdgeInsets.zero : EdgeInsets.fromLTRB(t.space4, w._header ? t.space1 : t.space4, t.space4, t.space4);
    Widget button(List<List<dynamic>> icon, String label, VoidCallback onPressed, {double turns = 0}) => UiIconButton(
          icon: AnimatedRotation(
            turns: turns,
            duration: context.uiAnimate ? t.motionFast : Duration.zero,
            curve: t.easeStandard,
            child: UiIcon(icon, size: 16),
          ),
          label: label,
          size: UiSize.sm,
          onPressed: onPressed,
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (w._header)
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: math.max(44, uiTouchPlatform(context) ? uiMinTouchTarget : 0)),
          child: Padding(
            padding: EdgeInsetsDirectional.only(start: w.flush ? t.space3 : t.space4, end: uiTouchPlatform(context) ? 0 : t.space2),
            child: Row(spacing: uiTouchPlatform(context) ? 0 : t.space1, children: [
              Expanded(
                child: w.title ??
                    (w.heading == null
                        ? const SizedBox.shrink()
                        : Semantics(
                            header: true,
                            child: Text(w.heading!,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: context.uiText.label.copyWith(fontSize: t.fontSizeMd, height: 1.35, fontWeight: FontWeight.w600, color: t.text)),
                          )),
              ),
              ...w.actions,
              if (w.collapsible)
                Semantics(
                  expanded: !_folded,
                  child: button(HugeIcons.strokeRoundedArrowDown01, _folded ? strings.expand : strings.collapse, _fold, turns: _folded ? -0.25 : 0),
                ),
              if (w.onClose != null) button(HugeIcons.strokeRoundedCancel01, strings.close, w.onClose!),
            ]),
          ),
        ),
      if (!_folded) ...[
        Flexible(
          fit: w.stretch && w._side || w.size != null && !w._side ? FlexFit.tight : FlexFit.loose,
          child: w.scrollable ? SingleChildScrollView(controller: _scroll, padding: padding, child: w.child) : Padding(padding: padding, child: w.child),
        ),
        if (w.footer != null)
          DecoratedBox(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: t.border))),
            child: Padding(padding: EdgeInsets.symmetric(horizontal: t.space4, vertical: t.space3), child: w.footer),
          ),
      ],
    ]);
  }
}

/// The resize handle, out of sight for a mouse until it is over it or focused; a finger always sees it.
class _Grip extends StatefulWidget {
  const _Grip({required this.child});
  final Widget child;

  @override
  State<_Grip> createState() => _GripState();
}

class _GripState extends State<_Grip> {
  bool _hovered = false, _focused = false, _held = false;

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (v) => setState(() => _focused = v),
        child: MouseRegion(
          opaque: false,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Listener(
            onPointerDown: (_) => setState(() => _held = true),
            onPointerUp: (_) => setState(() => _held = false),
            onPointerCancel: (_) => setState(() => _held = false),
            child: AnimatedOpacity(
              opacity: uiTouchPlatform(context) || _hovered || _focused || _held ? 1 : 0,
              alwaysIncludeSemantics: true,
              duration: context.uiAnimate ? context.ui.motionFast : Duration.zero,
              child: widget.child,
            ),
          ),
        ),
      );
}

/// Reports its child's laid-out width or height after the frame, whenever it changes (the entry slide is a
/// paint transform, so it doesn't count).
class _ExtentReporter extends SingleChildRenderObjectWidget {
  const _ExtentReporter({required this.axis, required this.onExtent, super.child});
  final Axis axis;
  final ValueChanged<double> onExtent;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderExtentReporter(axis, onExtent);

  @override
  void updateRenderObject(BuildContext context, _RenderExtentReporter renderObject) => renderObject.update(axis, onExtent);
}

class _RenderExtentReporter extends RenderProxyBox {
  _RenderExtentReporter(this.axis, this.onExtent);
  Axis axis;
  ValueChanged<double> onExtent;

  // The gap it is told with can change without its size changing, so it is reported again.
  void update(Axis a, ValueChanged<double> f) {
    axis = a;
    onExtent = f;
    if (hasSize) _tell();
  }

  @override
  void performLayout() {
    super.performLayout();
    _tell();
  }

  void _tell() => SchedulerBinding.instance.addPostFrameCallback((_) {
        if (attached && hasSize) onExtent(axis == Axis.horizontal ? size.width : size.height);
      });
}

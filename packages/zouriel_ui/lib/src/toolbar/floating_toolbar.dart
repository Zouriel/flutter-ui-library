import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../button/button.dart';
import '../core/icon.dart';
import '../core/interactive.dart';
import '../core/types.dart';
import '../overlay/anchored.dart';
import '../overlay/tooltip.dart';
import '../theme/theme.dart';
import 'place.dart';
import 'roving.dart';

/// Between controls, and what a group's divider takes (a 1px line, 3px each side, and one more gap).
const double _gap = 2;
const double _divider = 9;

/// The smallest cell of the bar.
const double _cell = 32;

/// After `quiet` ends, before the bar comes back.
const Duration _settle = Duration(milliseconds: 120);

/// One control of a [UiFloatingToolbar] (the web `*uiToolbarItem`).
@immutable
class UiToolbarItem {
  const UiToolbarItem({required this.label, required this.child, this.group = false, this.keepOpen = false});

  /// Names it in the More menu, where it is drawn when the bar has no room for it. It is built again there, so
  /// keep its state in your own widget.
  final String label;
  final Widget child;

  /// Starts a new group: a divider before it.
  final bool group;

  /// Leave the More menu open after a press on it (pickers, sliders, steppers).
  final bool keepOpen;
}

/// `ui-floating-toolbar` (0.132.0): a small bar of controls beside something on a canvas, such as the selected object.
///
/// Put it in the [Stack] over the canvas, one that isn't itself scaled (it is a [Positioned]), and give it [anchor], the object's
/// bounds in that Stack, and [avoid], the frame the design is drawn in. It stands beside that frame, level with the object, when there
/// is room (as a column, unless [orientation] says otherwise); else above the object, or below it, or beside it; and covers
/// it only when there is nowhere else (see [uiPlaceToolbar]). What doesn't fit goes under a More button, with its label.
///
/// For a drag at the screen's frame rate call [UiFloatingToolbarState.moveTo] (with a `GlobalKey`), which moves it without
/// rebuilding; or set [quiet] and it is out of the way until the drag ends.
///
/// Keyboard: one Tab stop, then the arrow keys, Home and End between the buttons. Fields, sliders and radio groups keep a Tab stop of their own.
class UiFloatingToolbar extends StatefulWidget {
  const UiFloatingToolbar({
    super.key,
    required this.label,
    required this.items,
    this.anchor,
    this.avoid,
    this.bounds,
    this.orientation,
    this.margin = 8,
    this.gap = 12,
    this.gapAbove,
    this.below = false,
    this.quiet = false,
    this.moreLabel,
  });

  /// Names it for screen readers ("Text", "Selection").
  final String label;
  final List<UiToolbarItem> items;

  /// What it sits beside, in the Stack. Null hides it.
  final Rect? anchor;

  /// What it should stay clear of altogether, in the Stack: the frame around the design. It stands beside it when there is room.
  final Rect? avoid;

  /// The area it stays inside, in the Stack. Null: the Stack.
  final Rect? bounds;

  /// A row or a column. Null (auto): a column beside [avoid] when that fits, else a row.
  final Axis? orientation;

  /// Px kept free inside the bounds.
  final double margin;

  /// Px between it and the anchor.
  final double gap;

  /// Px above the anchor, when it needs more room there (a rotate knob). Null: [gap].
  final double? gapAbove;

  /// Try below the anchor before above it (the web `placement="bottom"`).
  final bool below;

  /// Out of sight and out of the way while the anchor is dragged, resized or turned; back shortly (120ms) after.
  final bool quiet;

  /// The More button's name. [UiStrings.more] when null.
  final String? moreLabel;

  @override
  State<UiFloatingToolbar> createState() => UiFloatingToolbarState();
}

class UiFloatingToolbarState extends State<UiFloatingToolbar> {
  late final ValueNotifier<Rect?> _anchor = ValueNotifier(widget.anchor);
  final OverlayPortalController _more = OverlayPortalController();
  final FocusNode _moreFocus = FocusNode(debugLabel: 'UiFloatingToolbar more');
  final FocusScopeNode _panelFocus = FocusScopeNode(debugLabel: 'UiFloatingToolbar menu');
  final ScrollController _scroll = ScrollController();

  /// What each control measured, by its place and name.
  final Map<String, Size> _sizes = {};
  UiToolbarSide _side = UiToolbarSide.top;
  bool _vertical = false;
  bool _settling = false;
  Timer? _settleTimer;

  /// Which side of the anchor it is on.
  UiToolbarSide get side => _side;

  /// It is a column now.
  bool get vertical => _vertical;

  /// Follows an anchor that moves every frame, without rebuilding the bar. The next [UiFloatingToolbar.anchor] takes
  /// over from it.
  void moveTo(Rect anchor) => _anchor.value = anchor;

  @override
  void didUpdateWidget(UiFloatingToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget;
    if (widget.anchor != old.anchor) _anchor.value = widget.anchor;
    if (widget.quiet != old.quiet) {
      _settleTimer?.cancel();
      _settling = true;
      if (!widget.quiet) {
        _settleTimer = Timer(_settle, () {
          if (mounted) setState(() => _settling = false);
        });
      }
    }
    if (widget.quiet || widget.anchor == null) _closeLater();
    final keys = {for (var i = 0; i < widget.items.length; i++) _key(i)};
    _sizes.removeWhere((k, _) => !keys.contains(k));
  }

  @override
  void dispose() {
    _settleTimer?.cancel();
    _anchor.dispose();
    _moreFocus.dispose();
    _panelFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  String _key(int i) => '$i ${widget.items[i].label}';

  void _closeLater() {
    if (!_more.isShowing) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _more.isShowing) _close();
    });
  }

  void _open() {
    setState(_more.show);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _more.isShowing) (_panelFocus.traversalDescendants.firstOrNull ?? _panelFocus).requestFocus();
    });
  }

  void _close() {
    // Focus goes back to the button, unless the press moved it somewhere of its own.
    final inside = _panelFocus.hasFocus;
    setState(_more.hide);
    if (inside) _moreFocus.requestFocus();
  }

  void _measured(int i, Size size) {
    if (!mounted || i >= widget.items.length || _sizes[_key(i)] == size || size.isEmpty) return;
    setState(() => _sizes[_key(i)] = size);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(child: LayoutBuilder(builder: (context, c) => _bar(context, c.biggest)));
  }

  Widget _bar(BuildContext context, Size room) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    final touch = uiTouchPlatform(context);
    final items = widget.items;
    // Under a finger the controls bring their own 48px, the space round the drawn button included.
    final min = touch ? uiMinTouchTarget : _cell;
    final edge = touch ? 1.0 : 5.0;
    final area = widget.bounds ?? (Offset.zero & room);
    final known = items.isNotEmpty && [for (var i = 0; i < items.length; i++) i].every((i) => _sizes.containsKey(_key(i)));
    Size sizeOf(int i) => _sizes[_key(i)] ?? Size.square(min);

    // How thick a column of these controls is.
    final thickness = [min, for (var i = 0; i < items.length; i++) sizeOf(i).width].reduce(math.max) + 2 * edge;
    final avoid = widget.avoid;
    final need = thickness + widget.gap + widget.margin;
    final vertical = switch (widget.orientation) {
      Axis.vertical => true,
      Axis.horizontal => false,
      null => avoid != null && known && (avoid.left - area.left >= need || area.right - avoid.right >= need),
    };
    _vertical = vertical;
    final lengths = [
      for (var i = 0; i < items.length; i++) math.max(min, vertical ? sizeOf(i).height : sizeOf(i).width) + (i > 0 && items[i].group ? _divider : 0),
    ];
    final along = (vertical ? area.height : area.width) - 2 * widget.margin - 2 * edge;
    final n = known ? uiFitCount(lengths, along, min, gap: _gap) : items.length;
    final hidden = items.sublist(n);
    if (hidden.isEmpty) _closeLater();
    final cells = n + (hidden.isEmpty ? 0 : 1);
    final length = lengths.take(n).fold(0.0, (a, b) => a + b) + (hidden.isEmpty ? 0 : min) + _gap * math.max(0, cells - 1) + 2 * edge;
    final across = [min, for (var i = 0; i < n; i++) sizeOf(i).height].reduce(math.max) + 2 * edge;
    final size = vertical ? Size(thickness, length) : Size(length, across);

    final axis = vertical ? Axis.vertical : Axis.horizontal;
    final moreText = widget.moreLabel ?? context.uiStrings.more;
    Widget cell(Widget child) => ConstrainedBox(
          constraints: BoxConstraints(minWidth: min, minHeight: min),
          child: Center(widthFactor: 1, heightFactor: 1, child: child),
        );
    final bar = Semantics(
      container: true,
      explicitChildNodes: true,
      label: widget.label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(theme.radius(t.radiusLg)),
          boxShadow: t.shadow2,
        ),
        child: Padding(
          padding: EdgeInsets.all(edge),
          child: DefaultTextStyle.merge(
            style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, color: t.text),
            child: UiRovingGroup(
              axis: axis,
              child: Flex(direction: axis, mainAxisSize: MainAxisSize.min, spacing: _gap, children: [
                for (var i = 0; i < n; i++) ...[
                  if (i > 0 && items[i].group) _Line(axis: axis),
                  KeyedSubtree(
                    key: ValueKey(_key(i)),
                    child: cell(_Measure(onSize: (s) => _measured(i, s), child: items[i].child)),
                  ),
                ],
                if (hidden.isNotEmpty)
                  UiAnchoredOverlay(
                    controller: _more,
                    placement: vertical ? UiPlacement.end : UiPlacement.bottomEnd,
                    gap: 8,
                    onDismiss: _close,
                    panelBuilder: (context, _) => _menu(context, hidden, moreText, touch),
                    child: cell(Semantics(
                      expanded: _more.isShowing,
                      child: UiIconButton(
                        icon: UiIcon(HugeIcons.strokeRoundedMoreHorizontal, size: 16),
                        label: moreText,
                        size: UiSize.sm,
                        focusNode: _moreFocus,
                        onPressed: () => _more.isShowing ? _close() : _open(),
                      ),
                    )),
                  ),
              ]),
            ),
          ),
        ),
      ),
    );

    return ValueListenableBuilder<Rect?>(
      valueListenable: _anchor,
      child: bar,
      builder: (context, anchor, child) {
        final shown = anchor != null && known;
        final quiet = widget.quiet || _settling;
        final at = anchor == null
            ? (offset: Offset.zero, side: _side)
            : uiPlaceToolbar(anchor, size, area, margin: widget.margin, gap: widget.gap, gapAbove: widget.gapAbove, below: widget.below, avoid: avoid);
        _side = at.side;
        final visible = shown && !quiet;
        return Stack(clipBehavior: Clip.none, children: [
          // Whole px: text on half a pixel is blurred.
          Positioned(
            left: at.offset.dx.roundToDouble(),
            top: at.offset.dy.roundToDouble(),
            child: UiTooltipSide(
              // Beside a column, away from what it belongs to: a tooltip above would cover the button before.
              side: !vertical ? null : at.side == UiToolbarSide.left ? UiTooltipPosition.left : UiTooltipPosition.right,
              child: IgnorePointer(
                ignoring: !visible,
                child: ExcludeFocus(
                  excluding: !shown,
                  child: ExcludeSemantics(
                    excluding: !shown,
                    // Gone at once, so it never trails a drag; it fades back in.
                    child: AnimatedOpacity(
                      opacity: visible ? 1 : 0,
                      duration: visible && context.uiAnimate ? t.motionFast : Duration.zero,
                      curve: t.easeStandard,
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]);
      },
    );
  }

  Widget _menu(BuildContext context, List<UiToolbarItem> hidden, String label, bool touch) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    final mq = MediaQuery.sizeOf(context);
    return UiTooltipSide(
      side: null,
      show: false,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        scopesRoute: true,
        namesRoute: true,
        label: label,
        child: FocusScope(
          node: _panelFocus,
          onKeyEvent: (_, e) {
            if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return KeyEventResult.ignored;
            _close();
            return KeyEventResult.handled;
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: 180, maxWidth: math.min(320, mq.width - 16), maxHeight: math.min(mq.height * 0.6, 420)),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: t.surfaceRaised,
                border: Border.all(color: t.border),
                borderRadius: BorderRadius.circular(theme.radius()),
                boxShadow: t.shadow2,
              ),
              child: IntrinsicWidth(
                child: SingleChildScrollView(
                  controller: _scroll,
                  padding: EdgeInsets.all(t.space1 + 1),
                  child: DefaultTextStyle.merge(
                    style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.text),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                      for (var i = 0; i < hidden.length; i++) ...[
                        if (i > 0 && hidden[i].group) Padding(padding: EdgeInsets.symmetric(vertical: t.space1), child: SizedBox(height: 1, child: ColoredBox(color: t.border))),
                        _MenuRow(item: hidden[i], height: touch ? uiMinTouchTarget : 36, onPressed: hidden[i].keepOpen ? null : _close),
                      ],
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A control in the More menu, with its name beside it: a press on the name is a press on the control.
class _MenuRow extends StatefulWidget {
  const _MenuRow({required this.item, required this.height, required this.onPressed});
  final UiToolbarItem item;
  final double height;

  /// Told after a press on the control; null keeps the menu open.
  final VoidCallback? onPressed;

  @override
  State<_MenuRow> createState() => _MenuRowState();
}

class _MenuRowState extends State<_MenuRow> {
  final FocusNode _node = FocusNode(debugLabel: 'UiFloatingToolbar row', canRequestFocus: false, skipTraversal: true);
  bool _hovered = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  void _forward() {
    final target = _node.traversalDescendants.firstOrNull;
    final c = target?.context;
    if (c == null) return;
    target!.requestFocus();
    Actions.maybeInvoke(c, const ActivateIntent());
    _done();
  }

  void _done() {
    final close = widget.onPressed;
    // After the control has had its press.
    if (close != null) scheduleMicrotask(() => mounted ? close() : null);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: DecoratedBox(
        decoration: BoxDecoration(color: _hovered ? t.elevatedHover : null, borderRadius: BorderRadius.circular(context.uiTheme.radius(t.radiusXs))),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: widget.height),
          child: Row(children: [
            Focus(
              focusNode: _node,
              // The control's own press: seen here without taking it.
              child: _TapWatch(
                onTap: _done,
                child: ConstrainedBox(constraints: BoxConstraints(minWidth: math.max(_cell, widget.height)), child: Center(widthFactor: 1, child: widget.item.child)),
              ),
            ),
            Expanded(
              // The control has its own name; this is the same words to look at, and more to press.
              child: ExcludeSemantics(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _forward,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Container(
                      height: widget.height,
                      alignment: AlignmentDirectional.centerStart,
                      padding: EdgeInsetsDirectional.only(start: t.space2, end: t.space3),
                      child: Text(widget.item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Hears a tap, or an activation from the keyboard, on a control inside, which keeps it.
class _TapWatch extends StatefulWidget {
  const _TapWatch({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_TapWatch> createState() => _TapWatchState();
}

class _TapWatchState extends State<_TapWatch> {
  Offset? _down;
  LogicalKeyboardKey? _key;

  static final _activates = {LogicalKeyboardKey.enter, LogicalKeyboardKey.numpadEnter, LogicalKeyboardKey.space};

  final FocusNode _focus = FocusNode(canRequestFocus: false, skipTraversal: true);

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _focus.dispose();
    super.dispose();
  }

  /// Heard ahead of the control, which keeps the key to itself. The whole press has to be here: the menu opened by
  /// Enter doesn't close as that key comes up.
  bool _onKey(KeyEvent e) {
    if (e is KeyDownEvent) _key = _focus.hasFocus && _activates.contains(e.logicalKey) ? e.logicalKey : null;
    if (e is KeyUpEvent && e.logicalKey == _key) {
      _key = null;
      if (_focus.hasFocus) widget.onTap();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => Focus(
        focusNode: _focus,
        child: Listener(
          onPointerDown: (e) => _down = e.position,
          onPointerUp: (e) {
            final from = _down;
            _down = null;
            if (from != null && (e.position - from).distance < 18) widget.onTap();
          },
          onPointerCancel: (_) => _down = null,
          child: widget.child,
        ),
      );
}

/// The line between two groups.
class _Line extends StatelessWidget {
  const _Line({required this.axis});
  final Axis axis;

  @override
  Widget build(BuildContext context) => Padding(
        padding: axis == Axis.horizontal ? const EdgeInsets.symmetric(horizontal: 3) : const EdgeInsets.symmetric(vertical: 3),
        child: SizedBox(width: axis == Axis.horizontal ? 1 : 20, height: axis == Axis.horizontal ? 20 : 1, child: ColoredBox(color: context.ui.border)),
      );
}

/// Reports its child's size after the frame, whenever it changes.
class _Measure extends SingleChildRenderObjectWidget {
  const _Measure({required this.onSize, super.child});
  final ValueChanged<Size> onSize;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasure(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasure renderObject) => renderObject.onSize = onSize;
}

class _RenderMeasure extends RenderProxyBox {
  _RenderMeasure(this.onSize);
  ValueChanged<Size> onSize;
  Size? _last;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _last) return;
    final now = _last = size;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached && _last == now) onSize(now);
    });
  }
}

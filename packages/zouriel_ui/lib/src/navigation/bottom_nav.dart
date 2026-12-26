import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../core/icon.dart';
import '../core/interactive.dart';
import '../dialog/blob_shape.dart';
import '../guidance/tour.dart';
import '../theme/glass_rim.dart';
import '../theme/theme.dart';

/// One choice in the blob a [UiBottomNav] item with [UiBottomNavItem.actions] opens.
@immutable
class UiBottomNavAction {
  const UiBottomNavAction({required this.label, required this.value, this.icon, this.description});

  final String label;
  final String value;
  final UiIconData? icon;

  /// A short line under the label.
  final String? description;
}

/// What [UiBottomNav.onAction] reports: the item that was open and the choice made in it.
@immutable
class UiBottomNavActionEvent {
  const UiBottomNavActionEvent({required this.item, required this.action});
  final String item;
  final String action;

  @override
  bool operator ==(Object other) => other is UiBottomNavActionEvent && other.item == item && other.action == action;

  @override
  int get hashCode => Object.hash(item, action);

  @override
  String toString() => 'UiBottomNavActionEvent($item, $action)';
}

/// One destination in a [UiBottomNav].
@immutable
class UiBottomNavItem {
  const UiBottomNavItem({required this.label, required this.value, this.icon, this.badge, this.anchor, this.actions = const []});

  final String label;
  final String value;

  /// A Hugeicons icon.
  final UiIconData? icon;

  /// A count or short tag shown on the icon in the danger colour ("3", "New").
  final String? badge;

  /// A tour anchor id ([UiTourAnchor]) for this destination, so a [UiTour] step can point at it.
  /// The anchor's box is the item's whole tile. Null: no anchor.
  final String? anchor;

  /// Choices this item opens instead of being a destination: pressing it leaves [UiBottomNav.active]
  /// alone and grows a blob up out of the button with these in it. The one chosen comes to
  /// [UiBottomNav.onAction].
  final List<UiBottomNavAction> actions;
}

/// Corner radius of the card, the concave joins, and the space between bar and card.
const double _radius = 20;
const double _fillet = 14;
const double _gap = 18;

/// The widest the neck gets, the least shoulder the card has beside it, and how far the card stays
/// from the edges of the screen.
const double _neck = 60;
const double _shoulder = 16;
const double _margin = 12;

/// Length of the fade when animations are off.
const Duration _fade = Duration(milliseconds: 140);

const Color _clear = Color(0x00000000);

/// `ui-bottom-nav`: the mobile bottom navigation bar: equal-width destinations with an icon over a
/// short label, the [active] one in the primary colour. A tap reports the value through [onChanged].
///
/// It is a set of buttons, not tabs (the web dropped `role="tablist"` for the same reason): the active
/// one is announced as selected (the web `aria-current="page"`), and a badge is read after the label.
/// The bar adds the bottom safe-area inset under its 56px row, so it can sit at the screen's edge.
///
/// An item with [UiBottomNavItem.actions] is a menu button: a blob grows up out of it, one shape with
/// the bar, holding the choices. A second press, a tap outside, Escape and the system's Back close it
/// (Back through a route of its own, so the page and its own Back handling never hear of it). It is
/// drawn in the nearest [Overlay], so nothing around the bar can cut it off.
///
/// [floating] makes it a pill that floats over the page: put it at the bottom of a [Stack] over the
/// content, which scrolls behind it, and leave [floatingSpace] at the end of that content.
class UiBottomNav extends StatefulWidget {
  const UiBottomNav({
    super.key,
    required this.items,
    this.active,
    this.onChanged,
    this.onAction,
    this.label,
    this.glass,
    this.radius,
    this.iconSize = 22,
    this.safeArea = true,
    this.floating = false,
  });

  final List<UiBottomNavItem> items;
  final String? active;
  final ValueChanged<String>? onChanged;

  /// One of an item's [UiBottomNavItem.actions] was chosen; the blob is closing.
  final ValueChanged<UiBottomNavActionEvent>? onAction;

  /// Accessible name; set it when a screen has more than one navigation.
  final String? label;
  final bool? glass;
  final bool? radius;
  final double iconSize;

  /// Pad the bottom by the system gesture/navigation bar height.
  final bool safeArea;

  /// A see-through pill over the page (380 wide at most, 12 from the edges and the safe area),
  /// whatever [glass] and [radius] say. It lays out as wide as it is given, centred, margins included.
  final bool floating;

  /// The room a [floating] bar takes at the bottom of the screen, safe area included: pad the end of
  /// a scroll view, or lift a toast or a button, by this much. The web's `UI_BOTTOM_NAV_FLOATING_SPACE`.
  static double floatingSpace(BuildContext context) => _margin + 56 + MediaQuery.paddingOf(context).bottom;

  @override
  State<UiBottomNav> createState() => _UiBottomNavState();
}

/// How the bar's surface is painted, shared by the bar at rest and the shape that takes its place.
class _Surface {
  const _Surface({required this.color, required this.line, required this.sigma, required this.rimTop, required this.rimEdge, required this.radius, required this.shade});
  final Color color;
  final Color line;

  /// Blur behind it; 0 when it isn't glass.
  final double sigma;
  final Color rimTop;
  final Color rimEdge;
  final double radius;

  /// The floating bar's shadow; transparent on a placed one.
  final Color shade;
}

/// What an open blob needs of the whole screen, on the root navigator: the system's Back, and presses
/// outside. An empty route, so Back takes it off and nothing else on the page hears of it: a
/// `PopScope` would also call every other one on the page. (`TapRegion` is no use beside it: it goes
/// quiet when its page isn't the current route.)
class _BlobRoute extends OverlayRoute<void> {
  _BlobRoute({required this.onBack, required this.onPress}) : super(requestFocus: false);
  VoidCallback? onBack;
  final PointerDownEventListener onPress;

  @override
  Iterable<OverlayEntry> createOverlayEntries() =>
      [OverlayEntry(builder: (_) => Listener(behavior: HitTestBehavior.translucent, onPointerDown: (e) => onBack == null ? null : onPress(e)))];

  @override
  bool didPop(void result) {
    onBack?.call();
    return super.didPop(result);
  }
}

/// Takes the tap of a press that only closes the blob: first in the arena, it wins when the finger
/// lifts, while a scroll under the finger still takes over.
class _TapTaker extends GestureArenaMember {
  @override
  void acceptGesture(int pointer) {}

  @override
  void rejectGesture(int pointer) {}
}

class _UiBottomNavState extends State<UiBottomNav> with SingleTickerProviderStateMixin {
  static const SpringDescription _opening = SpringDescription(mass: 1, stiffness: 260, damping: 24);
  static const SpringDescription _closing = SpringDescription(mass: 1, stiffness: 620, damping: 48);

  final OverlayPortalController _portal = OverlayPortalController();
  /// Keeps the portal alive when [UiBottomNav.floating] changes what is around it: a second one would
  /// lose the controller to the first one's end.
  final GlobalKey _portalKey = GlobalKey();
  final GlobalKey _barKey = GlobalKey();
  final GlobalKey _menuKey = GlobalKey();
  final Map<String, FocusNode> _buttons = {};
  final List<FocusNode> _options = [];

  /// 0 is the bar, 1 the open blob; a little past 1 while the spring overshoots.
  late final AnimationController _progress = AnimationController.unbounded(vsync: this)..addListener(_stopAtBar);

  /// The item whose blob is open, and the one whose blob is drawn: it outlasts [_open] while closing.
  String? _open;
  String? _shown;
  bool _fading = false;
  Size _menu = Size.zero;
  _BlobRoute? _back;

  UiBottomNavItem? get _item {
    for (final i in widget.items) {
      if (i.value == _shown && i.actions.isNotEmpty) return i;
    }
    return null;
  }

  @override
  void didUpdateWidget(UiBottomNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The open item was taken away, or lost its actions.
    if (_shown != null && _item == null) {
      _open = _shown = null;
      _progress.stop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _dropBack();
        if (mounted && _shown == null) _gone();
      });
    }
  }

  @override
  void dispose() {
    final back = _back;
    _back = null;
    back?.onBack = null;
    if (back != null) {
      // The navigator may be taking this page apart just now.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (back.isActive) back.navigator?.removeRoute(back);
      });
    }
    _progress.dispose();
    for (final n in [..._buttons.values, ..._options]) {
      n.dispose();
    }
    super.dispose();
  }

  void _press(UiBottomNavItem item) {
    if (item.actions.isEmpty) {
      _close(refocus: false);
      widget.onChanged?.call(item.value);
    } else if (_open == item.value) {
      _close();
    } else {
      _openBlob(item);
    }
  }

  void _choose(UiBottomNavItem item, UiBottomNavAction action) {
    if (_open == null) return;
    _close();
    widget.onAction?.call(UiBottomNavActionEvent(item: item.value, action: action.value));
  }

  void _openBlob(UiBottomNavItem item) {
    while (_options.length < item.actions.length) {
      _options.add(FocusNode(debugLabel: 'UiBottomNavAction ${_options.length}'));
    }
    // Another item's blob still closing: this one starts from the bar.
    if (_shown != item.value) {
      _progress.stop();
      _progress.value = 0;
      _menu = Size.zero;
    }
    setState(() {
      _open = _shown = item.value;
      _fading = !context.uiAnimate;
    });
    if (!_portal.isShowing) _portal.show();
    if (_back == null) {
      final route = _BlobRoute(
        onBack: () {
          _back = null;
          _close();
        },
        onPress: _pressAnywhere,
      );
      _back = route;
      Navigator.maybeOf(context, rootNavigator: true)?.push(route);
    }
    _run(1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _open == item.value && _options.first.context != null) _options.first.requestFocus();
    });
  }

  /// A press outside bar and blob closes, and does nothing else.
  void _pressAnywhere(PointerDownEvent e) {
    for (final key in [_barKey, _menuKey]) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderBox && box.hasSize && (Offset.zero & box.size).contains(box.globalToLocal(e.position))) return;
    }
    GestureBinding.instance.gestureArena.add(e.pointer, _TapTaker());
    _close(refocus: false);
  }

  void _dropBack() {
    final back = _back;
    _back = null;
    if (back == null) return;
    back.onBack = null;
    if (back.isActive) back.navigator?.removeRoute(back);
  }

  /// [refocus] puts focus back on the button; focus that is still in the blob goes there anyway.
  void _close({bool refocus = true}) {
    final button = _buttons[_open];
    if (_open == null) return;
    final inside = _options.any((n) => n.hasFocus);
    _dropBack();
    setState(() => _open = null);
    if ((refocus || inside) && button?.context != null) button!.requestFocus();
    _run(0);
  }

  void _run(double target) {
    // Keeps its place and speed, so it can turn round half way.
    if (_fading) {
      _progress.animateTo(target, duration: _fade).whenComplete(_arrived);
    } else {
      final spring = target > 0 ? _opening : _closing;
      _progress.animateWith(SpringSimulation(spring, _progress.value, target, _progress.velocity)).whenComplete(_arrived);
    }
  }

  /// Closing never bounces: the spring ends when less than a pixel is left.
  void _stopAtBar() {
    if (_open == null && _progress.isAnimating && _progress.value < 0.004) {
      _progress.stop();
      _progress.value = 0;
      _arrived();
    }
  }

  void _arrived() {
    if (mounted && _open == null && _shown != null) _gone();
  }

  /// Closed: the bar draws itself again.
  void _gone() {
    if (_portal.isShowing) _portal.hide();
    setState(() {
      _shown = null;
      _menu = Size.zero;
    });
    _progress.value = 0;
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent e) {
    if (_open == null || (e is! KeyDownEvent && e is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final k = e.logicalKey;
    if (k == LogicalKeyboardKey.escape) {
      _close();
      return KeyEventResult.handled;
    }
    if (k == LogicalKeyboardKey.tab) {
      final back = HardwareKeyboard.instance.isShiftPressed;
      final button = _buttons[_open];
      _close();
      // Like the browser's own Tab from the button: move on from there.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && button?.context != null) back ? button!.previousFocus() : button!.nextFocus();
      });
      return KeyEventResult.handled;
    }
    final count = _item?.actions.length ?? 0;
    if (count == 0) return KeyEventResult.ignored;
    final at = _options.take(count).toList().indexWhere((n) => n.hasPrimaryFocus);
    final next = switch (k) {
      LogicalKeyboardKey.arrowDown => (at + 1) % count,
      LogicalKeyboardKey.arrowUp => at <= 0 ? count - 1 : at - 1,
      LogicalKeyboardKey.home => 0,
      LogicalKeyboardKey.end => count - 1,
      _ => null,
    };
    if (next == null) return KeyEventResult.ignored;
    _options[next].requestFocus();
    return KeyEventResult.handled;
  }

  _Surface _surface(BuildContext context) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    if (widget.floating) {
      // The web's fixed pill: the page colour at 85%, CSS blur(10px) and shadow 0 8px 28px black 18%.
      return _Surface(color: t.bg.withValues(alpha: t.bg.a * 0.85), line: t.border, sigma: 10, rimTop: t.glassHighlightTop, rimEdge: t.glassHighlightEdge, radius: 28, shade: _clear.withValues(alpha: 0.18));
    }
    final glass = widget.glass ?? theme.config.glass;
    final r = (widget.radius ?? theme.config.radius) ? t.radius : 0.0;
    return glass
        ? _Surface(color: t.glassBg, line: t.glassBorder, sigma: t.glassBlur / 2, rimTop: t.glassHighlightTop, rimEdge: t.glassHighlightEdge, radius: r, shade: _clear)
        : _Surface(color: t.surface, line: t.border, sigma: 0, rimTop: _clear, rimEdge: _clear, radius: r, shade: _clear);
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.floating;
    final safe = widget.safeArea ? MediaQuery.paddingOf(context).bottom : 0.0;
    final surface = _surface(context);
    final r = BorderRadius.circular(surface.radius);
    final isGlass = f || surface.sigma > 0;

    Widget row({UiBottomNavItem? open, double turn = 0}) => SizedBox(
          height: f ? 54 : 56,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final item in widget.items)
              Expanded(
                child: open != null
                    ? _TileFace(item: item, active: item.value == widget.active || (item.value == open.value && _open != null), iconSize: widget.iconSize, turn: item.value == open.value ? turn : 0)
                    : _anchored(
                        item.anchor,
                        _BottomNavTile(
                          item: item,
                          active: item.value == widget.active,
                          iconSize: widget.iconSize,
                          expanded: item.actions.isEmpty ? null : item.value == _open,
                          focusNode: item.actions.isEmpty ? null : _buttons.putIfAbsent(item.value, () => FocusNode(debugLabel: 'UiBottomNav ${item.value}')),
                          onTap: () => _press(item),
                        ),
                      ),
              ),
          ]),
        );

    Widget bar = Container(
      decoration: BoxDecoration(color: surface.color, border: Border.all(color: surface.line), borderRadius: r),
      clipBehavior: Clip.antiAlias,
      padding: EdgeInsets.only(bottom: f ? 0 : safe),
      child: row(),
    );
    if (isGlass) {
      bar = UiGlassRim(borderRadius: r, child: bar);
      bar = ClipRRect(borderRadius: r, child: BackdropFilter(filter: ImageFilter.blur(sigmaX: surface.sigma, sigmaY: surface.sigma), child: bar));
    }
    if (surface.shade.a > 0) bar = CustomPaint(painter: _ShadePainter(null, surface.shade, surface.radius), child: bar);

    if (widget.items.any((i) => i.actions.isNotEmpty)) {
      final shown = _item;
      // While a blob is open the bar draws nothing of its own, only takes the presses: one shape in
      // the overlay carries bar and blob, so there is no seam. (When it only fades, the bar stays
      // until the shape has covered it.)
      bar = AnimatedBuilder(
        animation: _progress,
        builder: (context, child) => Opacity(opacity: shown != null && (!_fading || _progress.value >= 1) ? 0 : 1, alwaysIncludeSemantics: true, child: child),
        child: bar,
      );
      bar = OverlayPortal.overlayChildLayoutBuilder(
        key: _portalKey,
        controller: _portal,
        overlayChildBuilder: (context, info) {
          final item = _item;
          if (item == null) return const SizedBox.shrink();
          final anchor = MatrixUtils.transformRect(info.childPaintTransform, Offset.zero & info.childSize);
          return _blob(context, item, anchor, info.overlaySize, surface, (turn) => Padding(padding: EdgeInsets.fromLTRB(1, 1, 1, 1 + (f ? 0 : safe)), child: row(open: item, turn: turn)));
        },
        child: KeyedSubtree(key: _barKey, child: bar),
      );
    }

    bar = Semantics(
      container: true,
      explicitChildNodes: true,
      role: widget.label == null ? null : SemanticsRole.navigation,
      label: widget.label,
      child: bar,
    );
    if (!f) return bar;
    return Padding(
      padding: EdgeInsets.fromLTRB(_margin, 0, _margin, _margin + safe),
      child: Center(heightFactor: 1, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380), child: bar)),
    );
  }

  /// The shape and the choices on it, in overlay coordinates. [anchor] is the bar.
  Widget _blob(BuildContext context, UiBottomNavItem item, Rect anchor, Size view, _Surface surface, Widget Function(double turn) face) {
    final t = context.ui;
    final safeTop = MediaQuery.paddingOf(context).top;
    final index = widget.items.indexWhere((i) => i.value == item.value);
    final slot = (anchor.width - 2) / widget.items.length;
    final at = Directionality.of(context) == TextDirection.rtl ? widget.items.length - 1 - index : index;
    // Everything from here is measured from the bar's left edge.
    final mid = 1 + slot * (at + 0.5);
    final low = _margin - anchor.left, high = view.width - _margin - anchor.left;
    double leftFor(double width) => math.max(low, math.min(mid - width / 2, high - width));
    final cardLeft = leftFor(_menu.width), cardRight = cardLeft + _menu.width;
    final neck = math.min(_neck, slot);
    var neckLeft = math.max(mid - neck / 2, math.max(cardLeft, 0.0));
    var neckRight = math.min(mid + neck / 2, math.min(cardRight, anchor.width));
    // Too little shoulder to round (the first and last buttons): the card's side runs straight down
    // into the bar.
    if (neckLeft - cardLeft < _shoulder && cardLeft >= 0) neckLeft = cardLeft;
    if (cardRight - neckRight < _shoulder && cardRight <= anchor.width) neckRight = cardRight;

    final menu = Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.menu,
      label: item.label,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _onKey,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: math.min(208, view.width - 2 * _margin), maxWidth: math.min(320, view.width - 2 * _margin)),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(t.space2),
            child: IntrinsicWidth(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, a) in item.actions.indexed) _ActionRow(action: a, focusNode: i < _options.length ? _options[i] : null, onTap: () => _choose(item, a)),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return Positioned.fill(
      child: AnimatedBuilder(
        animation: _progress,
        child: menu,
        builder: (context, menu) {
          final v = _progress.value;
          final p = _menu.isEmpty ? 0.0 : (_fading ? 1.0 : math.max(0.0, v));
          final shape = UiBlobRiseGeometry(
            barWidth: anchor.width,
            barHeight: anchor.height,
            barRadius: surface.radius,
            neckLeft: neckLeft,
            neckRight: neckRight,
            cardLeft: cardLeft,
            cardRight: cardRight,
            cardHeight: _menu.height,
            gap: _gap,
            progress: p,
            radius: _radius,
            fillet: _fillet,
          );
          // One box for every layer: the bar, and all the card can reach when the spring overshoots.
          final box = Rect.fromLTRB(math.min(0, cardLeft) - 1, -(_gap + _menu.height) * 1.2, math.max(anchor.width, cardRight) + 1, anchor.height);
          final fade = _fading ? v.clamp(0.0, 1.0) : 1.0;
          // A placed bar has no shadow; its blob lies over the page and gets one as it grows.
          final shade = _clear.withValues(alpha: 0.18 * (widget.floating || _fading ? 1.0 : v.clamp(0.0, 1.0)));
          Widget skin = ColoredBox(color: surface.color);
          if (surface.sigma > 0) skin = BackdropFilter(filter: ImageFilter.blur(sigmaX: surface.sigma, sigmaY: surface.sigma), child: skin);
          return Stack(clipBehavior: Clip.none, children: [
            Positioned.fromRect(
              rect: box.shift(anchor.topLeft),
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: fade,
                    child: CustomPaint(
                      painter: _ShadePainter(shape, shade, 0, box.topLeft),
                      foregroundPainter: _LinePainter(shape, box.topLeft, surface),
                      child: ClipPath(clipper: _RiseClipper(shape, box.topLeft), child: skin),
                    ),
                  ),
                ),
              ),
            ),
            if (!_fading || v >= 1)
              Positioned.fromRect(rect: anchor, child: IgnorePointer(child: ExcludeSemantics(child: face(_fading ? (_open == null ? 0 : 1) : v.clamp(0.0, 1.0))))),
            Positioned.fill(
              child: CustomSingleChildLayout(
                delegate: _MenuLayout(anchor: anchor, leftFor: leftFor, menu: _menu, safeTop: safeTop),
                // The space between the choices isn't the page.
                child: MetaData(
                  key: _menuKey,
                  behavior: _open == null ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
                  child: IgnorePointer(
                    ignoring: _open == null,
                    child: ExcludeFocus(
                      excluding: _open == null,
                      // The choices come in just after the shape has room for them.
                      child: Opacity(
                        opacity: _menu.isEmpty ? 0 : (_fading ? fade : ((v - 0.45) / 0.45).clamp(0.0, 1.0)),
                        alwaysIncludeSemantics: _open != null,
                        child: ClipRRect(
                          clipper: _CardClipper(shape),
                          child: _Measured(onChange: (s) => mounted && s != _menu ? setState(() => _menu = s) : null, child: menu!),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// Puts the choices where the open card is: over the button, moved to stay on screen, and no taller
/// than the room above the bar.
class _MenuLayout extends SingleChildLayoutDelegate {
  const _MenuLayout({required this.anchor, required this.leftFor, required this.menu, required this.safeTop});
  final Rect anchor;
  final double Function(double width) leftFor;
  final Size menu;
  final double safeTop;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth, maxHeight: math.max(120, anchor.top - safeTop - _gap - _margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(anchor.left + leftFor(childSize.width), anchor.top - _gap - childSize.height);

  @override
  bool shouldRelayout(_MenuLayout old) => old.anchor != anchor || old.menu != menu || old.safeTop != safeTop;
}

class _RiseClipper extends CustomClipper<Path> {
  const _RiseClipper(this.shape, this.origin);
  final UiBlobRiseGeometry shape;
  final Offset origin;

  @override
  Path getClip(Size size) => uiBlobRise(shape).path.shift(-origin);

  @override
  bool shouldReclip(_RiseClipper old) => old.shape != shape || old.origin != origin;
}

/// The card as it is now, in the coordinates of the finished one.
class _CardClipper extends CustomClipper<RRect> {
  const _CardClipper(this.shape);
  final UiBlobRiseGeometry shape;

  @override
  RRect getClip(Size size) {
    final rise = uiBlobRise(shape);
    final to = Offset(-shape.cardLeft, shape.gap + shape.cardHeight);
    return RRect.fromRectAndRadius(rise.card.shift(to), Radius.circular(rise.cardRadius));
  }

  @override
  bool shouldReclip(_CardClipper old) => old.shape != shape;
}

/// The floating bar's shadow, only where it falls outside the shape: a see-through surface must not
/// show its own shadow. Without a [shape] it is that of the bar at rest, a pill of [radius].
class _ShadePainter extends CustomPainter {
  const _ShadePainter(this.shape, this.color, this.radius, [this.origin = Offset.zero]);
  final UiBlobRiseGeometry? shape;
  final Color color;
  final double radius;
  final Offset origin;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    final path = shape == null ? (Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)))) : uiBlobRise(shape!).path.shift(-origin);
    final outside = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect((Offset.zero & size).inflate(90))
      ..addPath(path, Offset.zero);
    canvas
      ..save()
      ..clipPath(outside)
      // CSS `0 8px 28px`: a deviation of half the blur.
      ..drawPath(path.shift(const Offset(0, 8)), Paint()..color = color..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14))
      ..restore();
  }

  @override
  bool shouldRepaint(_ShadePainter old) => old.shape != shape || old.color != color || old.radius != radius || old.origin != origin;
}

/// The bar's border and glass rim ([UiGlassRim]) carried round the whole shape.
class _LinePainter extends CustomPainter {
  const _LinePainter(this.shape, this.origin, this.surface);
  final UiBlobRiseGeometry shape;
  final Offset origin;
  final _Surface surface;

  @override
  void paint(Canvas canvas, Size size) {
    final path = uiBlobRise(shape).path.shift(-origin);
    Paint stroke(double width, Color color, [BlendMode mode = BlendMode.srcOver]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color
      ..blendMode = mode;
    final solid = surface.color.withValues(alpha: 1);
    canvas.save();
    canvas.clipPath(path);
    // The box inside the border, less the same box 1 smaller (edge) and 1 lower (top).
    if (surface.rimEdge.a > 0) {
      canvas.saveLayer(null, Paint());
      canvas.drawPath(path, stroke(4, surface.rimEdge));
      canvas.drawPath(path, stroke(2, solid, BlendMode.dstOut));
      canvas.restore();
    }
    if (surface.rimTop.a > 0) {
      final lower = path.shift(const Offset(0, 1));
      canvas.saveLayer(null, Paint());
      canvas.drawPath(path, Paint()..color = surface.rimTop);
      canvas.drawPath(lower, Paint()..color = solid..blendMode = BlendMode.dstOut);
      canvas.drawPath(lower, stroke(2, surface.rimTop, BlendMode.src));
      canvas.drawPath(path, stroke(2, solid, BlendMode.dstOut));
      canvas.restore();
    }
    canvas.drawPath(path, stroke(2, surface.line));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.shape != shape || old.origin != origin || old.surface.line != surface.line || old.surface.rimTop != surface.rimTop || old.surface.rimEdge != surface.rimEdge;
}

/// Reports its child's size after layout, whenever it changes.
class _Measured extends SingleChildRenderObjectWidget {
  const _Measured({required this.onChange, required super.child});
  final ValueChanged<Size> onChange;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderMeasured(onChange);

  @override
  void updateRenderObject(BuildContext context, _RenderMeasured renderObject) => renderObject.onChange = onChange;
}

class _RenderMeasured extends RenderProxyBox {
  _RenderMeasured(this.onChange);
  ValueChanged<Size> onChange;
  Size? _reported;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _reported) return;
    _reported = size;
    final s = size;
    WidgetsBinding.instance.addPostFrameCallback((_) => attached ? onChange(s) : null);
  }
}

/// One choice: a row of at least 56, icon, label and a line under it.
class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.action, required this.focusNode, required this.onTap});
  final UiBottomNavAction action;
  final FocusNode? focusNode;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final text = context.uiText.body;
    return Semantics(
      container: true,
      role: SemanticsRole.menuItem,
      child: UiInteractive(
        onTap: onTap,
        focusNode: focusNode,
        padTouchTarget: false,
        pressScale: false,
        semanticLabel: action.description == null ? action.label : '${action.label}, ${action.description}',
        excludeChildSemantics: true,
        builder: (context, s) => AnimatedContainer(
          duration: context.uiAnimate ? t.motionFast : Duration.zero,
          curve: t.easeStandard,
          constraints: const BoxConstraints(minHeight: 56),
          padding: EdgeInsets.symmetric(horizontal: t.space3, vertical: t.space2),
          decoration: BoxDecoration(color: s.hovered || s.pressed ? t.surfaceHover : t.surfaceHover.withValues(alpha: 0), borderRadius: BorderRadius.circular(12)),
          foregroundDecoration: s.focused ? BoxDecoration(border: Border.all(color: t.borderFocus, width: 2), borderRadius: BorderRadius.circular(12)) : null,
          child: Row(spacing: t.space3, children: [
            if (action.icon != null) UiIcon(action.icon!, size: 22, color: t.primary),
            Flexible(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(action.label, style: text.copyWith(fontSize: t.fontSizeMd, fontWeight: FontWeight.w600, height: 1.35, color: t.text)),
                if (action.description != null) Text(action.description!, style: text.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.textMuted)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Wraps [child] in a [UiTourAnchor] when [id] is set; otherwise returns it unchanged.
Widget _anchored(String? id, Widget child) => id == null || id.isEmpty ? child : UiTourAnchor(id: id, child: child);

class _BottomNavTile extends StatelessWidget {
  const _BottomNavTile({required this.item, required this.active, required this.iconSize, required this.onTap, this.expanded, this.focusNode});
  final UiBottomNavItem item;
  final bool active;
  final double iconSize;
  final VoidCallback onTap;

  /// Whether its choices are open; null for a plain destination.
  final bool? expanded;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final tile = UiInteractive(
      onTap: onTap,
      focusNode: focusNode,
      selected: active,
      padTouchTarget: false,
      semanticLabel: item.badge == null ? item.label : '${item.label}, ${item.badge}',
      excludeChildSemantics: true,
      builder: (context, s) => AnimatedContainer(
        duration: context.uiAnimate ? t.motionFast : Duration.zero,
        curve: t.easeStandard,
        // The bar clips its corners, so the focus ring sits inside the item.
        decoration: BoxDecoration(color: s.hovered || s.pressed ? t.surfaceHover : null),
        foregroundDecoration: s.focused ? BoxDecoration(border: Border.all(color: t.borderFocus, width: 2)) : null,
        child: _TileFace(item: item, active: active, lit: s.hovered || s.pressed, iconSize: iconSize),
      ),
    );
    // Said as a button that opens something: expanded or collapsed.
    return expanded == null ? tile : MergeSemantics(child: Semantics(expanded: expanded, child: tile));
  }
}

/// What a tile shows. [turn] 0 to 1 turns an item's own icon into a close cross: a plus and the cross
/// are the same strokes, so a plus just turns.
class _TileFace extends StatelessWidget {
  const _TileFace({required this.item, required this.active, required this.iconSize, this.lit = false, this.turn = 0});
  final UiBottomNavItem item;
  final bool active;
  final bool lit;
  final double iconSize;
  final double turn;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final fg = active ? t.primary : (lit ? t.text : t.textMuted);
    final iconColor = active ? fg : (t.icon ?? fg);
    Widget? icon = item.icon == null ? null : UiIcon(item.icon!, size: iconSize, color: iconColor);
    if (turn > 0) {
      icon = Transform.rotate(
        angle: math.pi / 4 * turn,
        child: Stack(children: [
          if (icon != null) Opacity(opacity: 1 - turn, child: icon),
          Opacity(opacity: turn, child: UiIcon(HugeIcons.strokeRoundedPlusSign, size: iconSize, color: iconColor)),
        ]),
      );
    }
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 2,
      children: [
        if (icon != null)
          Stack(clipBehavior: Clip.none, children: [
            icon,
            if (item.badge != null)
              PositionedDirectional(
                top: -6,
                end: -10,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 16),
                  height: 16,
                  padding: EdgeInsets.symmetric(horizontal: t.space1),
                  decoration: BoxDecoration(color: t.danger, borderRadius: BorderRadius.circular(t.radiusPill)),
                  alignment: Alignment.center,
                  child: Text(
                    item.badge!,
                    style: context.uiText.body.copyWith(fontSize: 11, fontWeight: FontWeight.w600, height: 16 / 11, color: t.dangerContrast, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                ),
              ),
          ]),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: t.space1),
          child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.uiText.body.copyWith(fontSize: 11, color: fg, height: 1.35)),
        ),
      ],
    );
  }
}

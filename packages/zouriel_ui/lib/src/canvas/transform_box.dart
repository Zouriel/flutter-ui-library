import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/interactive.dart';
import '../theme/theme.dart';
import 'handles.dart';

/// A box in stage units, rotated about its centre by [rotate] degrees.
@immutable
class UiBox {
  const UiBox({required this.x, required this.y, required this.w, required this.h, this.rotate = 0});

  final double x, y, w, h, rotate;

  Rect get rect => Rect.fromLTWH(x, y, w, h);
  Offset get center => Offset(x + w / 2, y + h / 2);

  UiBox copyWith({double? x, double? y, double? w, double? h, double? rotate}) =>
      UiBox(x: x ?? this.x, y: y ?? this.y, w: w ?? this.w, h: h ?? this.h, rotate: rotate ?? this.rotate);

  @override
  bool operator ==(Object other) => other is UiBox && other.x == x && other.y == y && other.w == w && other.h == h && other.rotate == rotate;

  @override
  int get hashCode => Object.hash(x, y, w, h, rotate);

  @override
  String toString() => 'UiBox($x, $y, $w x $h, ${rotate}deg)';
}

/// What a drag on the transform box does.
enum UiTransformMode { move, resize, rotate }

/// The body was pressed and released without moving.
@immutable
class UiTransformTap {
  const UiTransformTap({required this.globalPosition, required this.shift, required this.kind});
  final Offset globalPosition;
  final bool shift;
  final PointerDeviceKind kind;
}

/// The four resize cursors, by the direction they point: 0, 45, 90 and 135 degrees on screen (y down).
const _resizeCursors = [
  SystemMouseCursors.resizeLeftRight,
  SystemMouseCursors.resizeUpLeftDownRight,
  SystemMouseCursors.resizeUpDown,
  SystemMouseCursors.resizeUpRightDownLeft,
];

/// The resize cursor for a handle that drags edges [sx]/[sy] (-1, 0 or 1) on a box turned [rotate]
/// degrees: the handle's direction on screen, rounded to the nearest of the four resize cursors. A box
/// turned 90 degrees shows left-right on its top handle. (The web `uiResizeCursor`.)
MouseCursor uiResizeCursor(int sx, int sy, double rotate) {
  final deg = math.atan2(sy.toDouble(), sx.toDouble()) * 180 / math.pi + rotate;
  return _resizeCursors[(((deg % 180) + 180) % 180 / 45).round() % 4];
}

/// `ui-transform-box`: selection handles for an element on a design stage. Drag the body to move,
/// a handle to resize, the top knob to rotate. Put it in the stage's [Stack]: it lays itself out
/// from [box] (stage units) times [scale] (layout pixels per unit). Pointer movement is measured in
/// the stage's own coordinates, so dragging works on a stage that is itself scaled (a zoomed canvas).
///
/// Everything it draws keeps its size on screen (0.132.0) whatever scale the stage is drawn at, as long as
/// [pointerScale] says what that scale is. A box small on screen drops its edge handles, then its
/// corner handles move outside it, so the object stays visible; and a finger's worth of it (24px for a mouse), centred, always
/// moves it, reaching past the box when the box is smaller than that. The line is a hairline in a softer primary, on a faint halo;
/// [lineColor] and [lineWidth] change it.
///
/// It never changes [box]: it reports [onTransform] on every move and [onTransformEnd] once on
/// release, so the host decides what a change means (live preview or an undo step). Resizing
/// respects rotation: the opposite edge stays put on screen.
///
/// Modifiers: Shift keeps proportions while resizing and snaps rotation to 15 degrees; Alt resizes
/// from the centre. Keyboard (when focused): arrows nudge by one unit, Shift+arrow by ten,
/// Alt+arrow resizes (width with left/right, height with up/down), `[` / `]` rotate by 1 degree
/// (15 with Shift). Screen readers get the same as actions.
///
/// Touch: handles keep a 48dp target, the knob sits further out, and two fingers pinch: the box
/// grows or shrinks toward the point between them, proportions kept, and moves with them. A second
/// finger landing anywhere while one drags the box turns the drag into a pinch; a host that sees two
/// fingers land beside a small element can start one with [UiTransformBoxState.startPinch]. A pinch
/// reports as a resize.
///
/// Cursors: each resize handle's cursor points the way it drags on screen, so it turns with the box;
/// the knob shows grab, and grabbing while turning (Flutter has no custom cursor images, where the web
/// shows a curved arrow). During a mouse drag the cursor it started with stays on the whole app until
/// release, wherever the pointer goes.
class UiTransformBox extends StatefulWidget {
  const UiTransformBox({
    super.key,
    required this.box,
    this.scale = 1,
    this.pointerScale,
    this.lineColor,
    this.lineWidth = 1,
    this.resizable = true,
    this.rotatable = true,
    this.lockAspect = false,
    this.minSize = 4,
    this.disabled = false,
    this.label = '',
    this.showSize = false,
    this.cornersOnly = false,
    this.onTransformStart,
    this.onTransform,
    this.onTransformEnd,
    this.onActivate,
    this.onTap,
  });

  final UiBox box;

  /// Layout pixels per stage unit.
  final double scale;

  /// Screen pixels per stage unit, when the stage is itself drawn scaled ([scale] times every transform above it): the
  /// handles are sized from it. Defaults to [scale]. (0.132.0)
  final double? pointerScale;

  /// The outline (0.132.0): a colour, a soft primary when null, and its width in screen px.
  final Color? lineColor;
  final double lineWidth;
  final bool resizable;
  final bool rotatable;

  /// Keep proportions on every resize, not only with Shift.
  final bool lockAspect;

  /// Smallest width and height, in stage units.
  final double minSize;

  /// Hide the handles and ignore pointer, pinch and keys (drawn dashed).
  final bool disabled;

  /// Accessible name; "Selected element" when empty.
  final String label;

  /// Show a W x H readout under the box.
  final bool showSize;

  /// Only the four corner handles.
  final bool cornersOnly;

  final ValueChanged<UiTransformMode>? onTransformStart;
  final ValueChanged<UiBox>? onTransform;
  final ValueChanged<UiBox>? onTransformEnd;

  /// Double-tap (e.g. start editing text).
  final VoidCallback? onActivate;

  /// The body was pressed and released without moving: the box covers what is beneath, so this is
  /// how a host lets a tap reach it.
  final ValueChanged<UiTransformTap>? onTap;

  @override
  State<UiTransformBox> createState() => UiTransformBoxState();
}

class _DragState {
  _DragState({required this.mode, required this.handle, required this.pointer, required this.kind, required this.start, required this.origin, required this.startAngle});
  final UiTransformMode mode;
  final UiHandle? handle;
  final int pointer;
  final PointerDeviceKind kind;

  /// Stage-local pixels.
  final Offset start;
  final UiBox origin;
  final double startAngle;
  late UiBox last = origin;
  Offset latest = Offset.zero;
  bool moved = false;
}

class _PinchState {
  _PinchState({required this.points, required this.spread, required this.mid, required this.centre, required this.origin, required this.moved});
  final Map<int, Offset> points;
  final double spread;
  final Offset mid;
  final Offset centre;
  final UiBox origin;
  late UiBox last = origin;
  bool moved;
}

class UiTransformBoxState extends State<UiTransformBox> {
  final FocusNode _focus = FocusNode(debugLabel: 'UiTransformBox');
  bool _focusRing = false;
  _DragState? _drag;
  _PinchState? _pinch;
  bool _routed = false;
  UiBox? _nudged, _nudgedFrom;
  DateTime? _lastTap;
  Offset? _lastTapAt;

  /// The cursor a mouse drag started with, held until it ends.
  MouseCursor? _held;
  OverlayEntry? _heldEntry;

  /// Whether two fingers are pinching the box now.
  bool get pinching => _pinch != null;

  @override
  void dispose() {
    _releaseCursor(rebuild: false);
    _unroute();
    _focus.dispose();
    super.dispose();
  }

  RenderBox? get _stage {
    final self = context.findRenderObject();
    final parent = self?.parent;
    return parent is RenderBox ? parent : null;
  }

  Offset _local(Offset global) => _stage?.globalToLocal(global) ?? global;

  double get _px => widget.scale == 0 ? 1 : widget.scale;

  /// Layout pixels per screen pixel.
  double get _k {
    final on = widget.pointerScale ?? widget.scale;
    return on <= 0 ? 1 : _px / on;
  }

  /// The handles there when a resize began: none goes, or comes, under the pointer.
  Set<UiHandle>? _heldHandles;

  UiHandleLayout _layout(bool touch, {bool all = false}) =>
      uiHandleLayout(widget.box.w * _px / _k, widget.box.h * _px / _k, touch: touch, cornersOnly: widget.cornersOnly, allEdges: all);

  void _route() {
    if (_routed) return;
    _routed = true;
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onGlobal);
  }

  void _unroute() {
    if (!_routed) return;
    _routed = false;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onGlobal);
  }

  // ----- pointer ---------------------------------------------------------------------------------

  void _down(PointerDownEvent e, UiTransformMode mode, [UiHandle? handle]) {
    if (widget.disabled) return;
    final d = _drag;
    if (d != null) {
      // A second finger on the box while one drags it: a pinch.
      if (d.kind == PointerDeviceKind.touch && e.kind == PointerDeviceKind.touch && e.pointer != d.pointer) {
        startPinch(d.pointer, d.moved ? d.latest : _globalOf(d.start), e.pointer, e.position);
      }
      return;
    }
    if (_pinch != null) return;
    _focus.requestFocus();
    final origin = widget.box;
    final at = _local(e.position);
    final centre = origin.center * _px;
    _drag = _DragState(
      mode: mode,
      handle: handle,
      pointer: e.pointer,
      kind: e.kind,
      start: at,
      origin: origin,
      startAngle: math.atan2(at.dy - centre.dy, at.dx - centre.dx),
    )..latest = e.position;
    if (mode == UiTransformMode.resize) {
      final shown = {for (final p in _layout(uiTouchPlatform(context)).handles) p.handle};
      setState(() => _heldHandles = shown);
    }
    _route();
    if (e.kind != PointerDeviceKind.touch) {
      _holdCursor(switch (mode) {
        UiTransformMode.move => SystemMouseCursors.move,
        UiTransformMode.rotate => SystemMouseCursors.grabbing,
        UiTransformMode.resize => uiResizeCursor(handle!.sx, handle.sy, origin.rotate),
      });
    }
    widget.onTransformStart?.call(mode);
  }

  /// Shows [cursor] over the whole app, above every other region, until [_releaseCursor]: the drag
  /// keeps its cursor over other handles, the body and the host's own controls.
  void _holdCursor(MouseCursor cursor) {
    _releaseCursor(rebuild: false);
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay != null) {
      _heldEntry = OverlayEntry(builder: (_) => Positioned.fill(child: MouseRegion(key: const Key('ui-transform-held-cursor'), opaque: true, cursor: cursor)));
      overlay.insert(_heldEntry!);
    }
    // Without an overlay the box's own regions at least keep it.
    setState(() => _held = cursor);
  }

  void _releaseCursor({bool rebuild = true}) {
    _heldEntry?.remove();
    _heldEntry?.dispose();
    _heldEntry = null;
    if (_held == null) return;
    if (rebuild && mounted) {
      setState(() => _held = null);
    } else {
      _held = null;
    }
  }

  Offset _globalOf(Offset local) => _stage?.localToGlobal(local) ?? local;

  void _onGlobal(PointerEvent e) {
    final p = _pinch;
    if (p != null) {
      if (!p.points.containsKey(e.pointer)) return;
      if (e is PointerMoveEvent) {
        _pinchMove(e.pointer, e.position);
      } else if (e is PointerUpEvent || e is PointerCancelEvent) {
        _pinchEnd();
      }
      return;
    }
    final d = _drag;
    if (d == null) {
      _unroute();
      return;
    }
    if (e is PointerDownEvent) {
      // A second finger anywhere while one drags the box turns the drag into a pinch.
      if (d.kind == PointerDeviceKind.touch && e.kind == PointerDeviceKind.touch && e.pointer != d.pointer) {
        startPinch(d.pointer, d.latest, e.pointer, e.position);
      }
      return;
    }
    if (e.pointer != d.pointer) return;
    if (e is PointerMoveEvent) {
      _move(d, e.position);
    } else if (e is PointerUpEvent) {
      _end(d, e.position, cancelled: false);
    } else if (e is PointerCancelEvent) {
      _end(d, e.position, cancelled: true);
    }
  }

  void _move(_DragState d, Offset global) {
    d.latest = global;
    final at = _local(global);
    if (!d.moved) {
      // A finger wobbles: don't let a tap become a one-pixel move.
      final slop = d.kind == PointerDeviceKind.touch ? 6.0 : 1.0;
      if ((at - d.start).distance < slop * _k) return;
      d.moved = true;
    }
    final keys = HardwareKeyboard.instance;
    final dx = (at.dx - d.start.dx) / _px;
    final dy = (at.dy - d.start.dy) / _px;
    final o = d.origin;
    UiBox next;
    switch (d.mode) {
      case UiTransformMode.move:
        next = o.copyWith(x: o.x + dx, y: o.y + dy);
      case UiTransformMode.rotate:
        final centre = o.center * _px;
        final angle = math.atan2(at.dy - centre.dy, at.dx - centre.dx);
        var deg = o.rotate + (angle - d.startAngle) * 180 / math.pi;
        deg = ((deg % 360) + 540) % 360 - 180;
        if (keys.isShiftPressed) {
          deg = (deg / 15).round() * 15.0;
        } else {
          for (final r in const [-180.0, -90.0, 0.0, 90.0, 180.0]) {
            if ((deg - r).abs() < 3) deg = r;
          }
        }
        next = o.copyWith(rotate: (deg * 10).round() / 10);
      case UiTransformMode.resize:
        next = uiResizeBox(o, d.handle!.sx, d.handle!.sy, dx, dy,
            keepRatio: keys.isShiftPressed || widget.lockAspect, fromCenter: keys.isAltPressed, minSize: widget.minSize);
    }
    d.last = next;
    widget.onTransform?.call(next);
  }

  void _end(_DragState d, Offset global, {required bool cancelled}) {
    _drag = null;
    if (_heldHandles != null) setState(() => _heldHandles = null);
    _unroute();
    _releaseCursor();
    if (d.moved && d.last != d.origin) {
      widget.onTransformEnd?.call(d.last);
    } else if (!d.moved && !cancelled && d.mode == UiTransformMode.move) {
      widget.onTap?.call(UiTransformTap(globalPosition: global, shift: HardwareKeyboard.instance.isShiftPressed, kind: d.kind));
      final now = DateTime.now();
      if (_lastTap != null && now.difference(_lastTap!) < kDoubleTapTimeout && (global - _lastTapAt!).distance < kDoubleTapSlop) {
        _lastTap = null;
        widget.onActivate?.call();
      } else {
        _lastTap = now;
        _lastTapAt = global;
      }
    }
  }

  /// Starts a pinch from two pointers (ids and global positions), for a host that sees both
  /// fingers land off the box. A drag in progress hands over to it. Does nothing while disabled.
  void startPinch(int pointerA, Offset a, int pointerB, Offset b) {
    if (widget.disabled || _pinch != null || pointerA == pointerB) return;
    final from = _drag?.moved == true ? _drag!.last : widget.box;
    // A drag that already moved has told the host it started; the pinch carries on from it.
    final carried = _drag?.moved ?? false;
    _drag = null;
    if (_heldHandles != null) setState(() => _heldHandles = null);
    _releaseCursor();
    final la = _local(a), lb = _local(b);
    _pinch = _PinchState(
      points: {pointerA: la, pointerB: lb},
      spread: math.max(1, (lb - la).distance),
      mid: (la + lb) / 2,
      centre: from.center * _px,
      origin: from,
      moved: carried,
    );
    _route();
    if (carried) widget.onTransformStart?.call(UiTransformMode.resize);
  }

  void _pinchMove(int pointer, Offset global) {
    final p = _pinch!;
    p.points[pointer] = _local(global);
    final pts = p.points.values.toList();
    final a = pts[0], b = pts[1];
    final o = p.origin;
    final min = widget.minSize;
    // Equal from every side: one factor for both, never below the smallest size.
    final k = math.max((b - a).distance / p.spread, math.max(min / math.max(1e-6, o.w), min / math.max(1e-6, o.h)));
    final w = o.w * k, h = o.h * k;
    // The point between the fingers stays between them: the centre keeps its offset from it,
    // scaled, and the pair's movement carries both.
    final m = (a + b) / 2;
    final cx = o.x + o.w / 2 + (m.dx - p.mid.dx + (p.centre.dx - p.mid.dx) * (k - 1)) / _px;
    final cy = o.y + o.h / 2 + (m.dy - p.mid.dy + (p.centre.dy - p.mid.dy) * (k - 1)) / _px;
    p.last = o.copyWith(x: cx - w / 2, y: cy - h / 2, w: w, h: h);
    // Told on the first movement, so two fingers that land and lift change nothing.
    if (!p.moved) widget.onTransformStart?.call(UiTransformMode.resize);
    p.moved = true;
    widget.onTransform?.call(p.last);
  }

  void _pinchEnd() {
    final p = _pinch!;
    // Lifting either finger ends it; the other doesn't carry on as a drag, so nothing jumps.
    _pinch = null;
    _unroute();
    if (p.moved) widget.onTransformEnd?.call(p.last);
  }

  // ----- keyboard --------------------------------------------------------------------------------

  /// Builds on the last nudge when presses come faster than the host rebuilds (a held key).
  UiBox get _keyBase => _nudged != null && identical(_nudgedFrom, widget.box) ? _nudged! : widget.box;

  void _commit(UiBox next) {
    _nudgedFrom = widget.box;
    _nudged = next;
    widget.onTransformEnd?.call(next);
  }

  void _nudge(double dx, double dy) => _commit(_keyBase.copyWith(x: _keyBase.x + dx, y: _keyBase.y + dy));

  void _turn(double deg) => _commit(_keyBase.copyWith(rotate: _keyBase.rotate + deg));

  void _keyResize(double dw, double dh) {
    final base = _keyBase, min = widget.minSize;
    if (!widget.lockAspect || base.w == 0 || base.h == 0) {
      _commit(base.copyWith(w: math.max(min, base.w + dw), h: math.max(min, base.h + dh)));
      return;
    }
    final ratio = base.h / base.w;
    final w = math.max(min, dw != 0 ? base.w + dw : base.w + dh / ratio);
    _commit(base.copyWith(w: w, h: w * ratio));
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (widget.disabled || e is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final step = keys.isShiftPressed ? 10.0 : 1.0;
    final k = e.logicalKey;
    final moves = {
      LogicalKeyboardKey.arrowLeft: Offset(-step, 0),
      LogicalKeyboardKey.arrowRight: Offset(step, 0),
      LogicalKeyboardKey.arrowUp: Offset(0, -step),
      LogicalKeyboardKey.arrowDown: Offset(0, step),
    };
    final m = moves[k];
    if (m != null) {
      if (keys.isAltPressed) {
        if (!widget.resizable) return KeyEventResult.ignored;
        _keyResize(m.dx, m.dy);
      } else {
        _nudge(m.dx, m.dy);
      }
      return KeyEventResult.handled;
    }
    final turn = k == LogicalKeyboardKey.bracketLeft || k == LogicalKeyboardKey.braceLeft
        ? -1
        : k == LogicalKeyboardKey.bracketRight || k == LogicalKeyboardKey.braceRight
            ? 1
            : 0;
    if (turn != 0 && widget.rotatable) {
      _turn(turn * (keys.isShiftPressed ? 15.0 : 1.0));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  // ----- build -----------------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final touch = uiTouchPlatform(context);
    final b = widget.box;
    final w = b.w * _px, h = b.h * _px;
    final k = _k;
    final held = _heldHandles;
    final l = _layout(touch, all: held != null);
    final handles = held == null ? l.handles : [for (final p in l.handles) if (held.contains(p.handle)) p];
    final knob = touch ? 16.0 : 12.0;
    // Room around the box for the handles and the knob, inside this widget so they can be hit.
    final reach = [l.knob, l.body, for (final p in handles) p.hit].fold(Offset.zero & Size(w / k, h / k), (Rect a, Rect b) => a.expandToInclude(b));
    final m = ([-reach.left, -reach.top, reach.right - w / k, reach.bottom - h / k].reduce(math.max) + 2) * k;
    final box = Rect.fromLTWH(m, m, w, h);
    Rect at(Rect r) => Rect.fromLTWH(m + r.left * k, m + r.top * k, r.width * k, r.height * k);
    final enabled = !widget.disabled;
    final line = widget.lineColor ?? Color.lerp(t.surface, t.primary, 0.72)!;
    final halo = t.surface.withValues(alpha: 0.45);

    Widget claim(UiTransformMode mode, Widget child, {UiHandle? handle, MouseCursor cursor = SystemMouseCursors.basic}) => MouseRegion(
          cursor: enabled ? _held ?? cursor : MouseCursor.defer,
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: {
              _ClaimRecognizer: GestureRecognizerFactoryWithHandlers<_ClaimRecognizer>(_ClaimRecognizer.new, (r) => r.onDown = (e) => _down(e, mode, handle)),
            },
            child: child,
          ),
        );

    final children = <Widget>[
      // The outline (and the focus ring when reached by keyboard).
      Positioned.fromRect(
        rect: box,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(boxShadow: _focusRing ? [for (final s in t.focusRing) s.scale(k)] : null),
            child: CustomPaint(painter: _OutlinePainter(line, halo: halo, width: widget.lineWidth * k, px: k, dashed: widget.disabled)),
          ),
        ),
      ),
      if (enabled) Positioned.fromRect(key: const Key('ui-transform-body'), rect: at(l.body), child: claim(UiTransformMode.move, const SizedBox.expand(), cursor: SystemMouseCursors.move)),
      if (enabled && widget.rotatable) ...[
        Positioned(
          left: m + w / 2 - widget.lineWidth * k / 2,
          top: m - l.stem * k,
          width: widget.lineWidth * k,
          height: l.stem * k,
          child: IgnorePointer(child: ColoredBox(color: line)),
        ),
        Positioned.fromRect(
          key: const Key('ui-transform-rotate'),
          rect: at(l.knob),
          child: claim(
            UiTransformMode.rotate,
            Center(
              child: Container(
                width: knob * k,
                height: knob * k,
                decoration: BoxDecoration(color: t.primary, shape: BoxShape.circle, border: Border.all(color: t.surface, width: 2 * k)),
              ),
            ),
            cursor: _drag?.mode == UiTransformMode.rotate ? SystemMouseCursors.grabbing : SystemMouseCursors.grab,
          ),
        ),
      ],
      if (enabled && widget.resizable)
        for (final p in handles)
          Positioned.fromRect(
            key: Key('ui-transform-${p.handle.name}'),
            rect: at(p.hit),
            child: claim(
              UiTransformMode.resize,
              Stack(clipBehavior: Clip.none, children: [
                Positioned.fromRect(
                  rect: Rect.fromCircle(center: (p.dot - p.hit.topLeft) * k, radius: (touch ? 5 : 4) * k),
                  child: _HandleDot(key: Key('ui-transform-${p.handle.name}-dot'), touch: touch, halo: halo, px: k),
                ),
              ]),
              handle: p.handle,
              cursor: uiResizeCursor(p.handle.sx, p.handle.sy, b.rotate),
            ),
          ),
    ];
    if (widget.showSize) {
      final style = context.uiText.code.copyWith(fontSize: 11, height: 16 / 11, fontWeight: FontWeight.w500, color: t.primaryContrast, fontFeatures: const [FontFeature.tabularFigures()]);
      children.add(Positioned(
        left: m + w / 2 - 60,
        width: 120,
        top: m + h + (10 + (enabled && widget.resizable ? l.below : 0)) * k,
        child: IgnorePointer(
          child: Transform.scale(
            scale: k,
            alignment: Alignment.topCenter,
            child: Center(
            child: Transform.rotate(
              angle: -b.rotate * math.pi / 180,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: t.space1),
                decoration: BoxDecoration(color: t.primary, borderRadius: BorderRadius.circular(t.radiusXs)),
                child: Text('${b.w.round()} × ${b.h.round()}', style: style),
              ),
            ),
            ),
          ),
        ),
      ));
    }

    String fmt(double v) => v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
    final content = Semantics(
      container: true,
      focusable: enabled,
      label: widget.label.isEmpty ? 'Selected element' : widget.label,
      value: '${fmt(b.x)}, ${fmt(b.y)}, ${fmt(b.w)} by ${fmt(b.h)}${b.rotate != 0 ? ', ${fmt(b.rotate)} degrees' : ''}',
      customSemanticsActions: enabled
          ? {
              const CustomSemanticsAction(label: 'Move left'): () => _nudge(-1, 0),
              const CustomSemanticsAction(label: 'Move right'): () => _nudge(1, 0),
              const CustomSemanticsAction(label: 'Move up'): () => _nudge(0, -1),
              const CustomSemanticsAction(label: 'Move down'): () => _nudge(0, 1),
              if (widget.rotatable) const CustomSemanticsAction(label: 'Rotate clockwise'): () => _turn(15),
              if (widget.rotatable) const CustomSemanticsAction(label: 'Rotate counter-clockwise'): () => _turn(-15),
            }
          : null,
      child: Focus(
        focusNode: _focus,
        canRequestFocus: enabled,
        onKeyEvent: _onKey,
        onFocusChange: (v) => setState(() => _focusRing = v && FocusManager.instance.highlightMode == FocusHighlightMode.traditional),
        child: Stack(clipBehavior: Clip.none, children: children),
      ),
    );

    return Positioned(
      left: b.x * _px - m,
      top: b.y * _px - m,
      width: w + 2 * m,
      height: h + 2 * m,
      child: Transform.rotate(angle: b.rotate * math.pi / 180, child: content),
    );
  }
}

/// Resizes [o] by a pointer delta ([dx], [dy] in units) on the handle that drags edges [sx]/[sy]
/// (-1 left/top, 1 right/bottom, 0 untouched), in the box's own rotated frame, keeping the
/// opposite edge fixed on screen (or the centre, with [fromCenter]). The resize maths of
/// [UiTransformBox], for hosts that drive it themselves.
UiBox uiResizeBox(UiBox o, int sx, int sy, double dx, double dy, {bool keepRatio = false, bool fromCenter = false, double minSize = 4}) {
  final rad = o.rotate * math.pi / 180;
  final cos = math.cos(rad), sin = math.sin(rad);
  // Pointer delta along the box's own axes.
  final lx = dx * cos + dy * sin;
  final ly = -dx * sin + dy * cos;
  final factor = fromCenter ? 2 : 1;
  var w = sx == 0 ? o.w : math.max(minSize, o.w + sx * lx * factor);
  var h = sy == 0 ? o.h : math.max(minSize, o.h + sy * ly * factor);
  if (keepRatio && o.w > 0 && o.h > 0) {
    final ratio = o.w / o.h;
    if (sx != 0 && sy != 0) {
      // Follow whichever axis moved further, relative to its size.
      if ((w / o.w - 1).abs() > (h / o.h - 1).abs()) {
        h = w / ratio;
      } else {
        w = h * ratio;
      }
    } else if (sx != 0) {
      h = w / ratio;
    } else {
      w = h * ratio;
    }
    w = math.max(minSize, w);
    h = math.max(minSize, h);
  }
  // Where the centre goes: halfway along the growth, in the box's frame, then back to the stage.
  final shiftX = fromCenter || sx == 0 ? 0.0 : sx * (w - o.w) / 2;
  final shiftY = fromCenter || sy == 0 ? 0.0 : sy * (h - o.h) / 2;
  final cx = o.x + o.w / 2 + shiftX * cos - shiftY * sin;
  final cy = o.y + o.h / 2 + shiftX * sin + shiftY * cos;
  return o.copyWith(x: cx - w / 2, y: cy - h / 2, w: w, h: h);
}

/// Claims a pointer the moment it lands (the web `touch-action: none`), so a scrolling parent
/// doesn't take a drag on a handle, and reports the down. Movement is followed by the box itself.
class _ClaimRecognizer extends OneSequenceGestureRecognizer {
  void Function(PointerDownEvent e)? onDown;

  @override
  bool isPointerAllowed(PointerDownEvent event) => (event.kind != PointerDeviceKind.mouse || event.buttons == kPrimaryButton) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolvePointer(event.pointer, GestureDisposition.accepted);
    onDown?.call(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) stopTrackingPointer(event.pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'transform box claim';
}

class _HandleDot extends StatelessWidget {
  const _HandleDot({super.key, required this.touch, required this.halo, required this.px});
  final bool touch;
  final Color halo;

  /// Layout pixels per screen pixel.
  final double px;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: t.surface,
        border: Border.all(color: t.primary, width: px),
        shape: touch ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: touch ? null : BorderRadius.circular(2 * px),
        boxShadow: [BoxShadow(color: halo, spreadRadius: px)],
      ),
    );
  }
}

/// A hairline round the outside of the box, with a halo of the surface round that so it reads on any picture.
class _OutlinePainter extends CustomPainter {
  const _OutlinePainter(this.color, {required this.halo, required this.width, required this.px, required this.dashed});
  final Color color, halo;
  final double width, px;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color c, double w) => Paint()
      ..color = c
      ..style = PaintingStyle.stroke
      ..strokeWidth = w;
    final box = Offset.zero & size;
    canvas.drawRect(box.inflate(width + px / 2), stroke(halo, px));
    final p = stroke(color, width);
    final r = box.inflate(width / 2);
    if (!dashed) {
      canvas.drawRect(r, p);
      return;
    }
    final path = Path()..addRect(r);
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 8 * px) {
        canvas.drawPath(metric.extractPath(d, math.min(d + 4 * px, metric.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_OutlinePainter old) => old.color != color || old.halo != halo || old.width != width || old.px != px || old.dashed != dashed;
}

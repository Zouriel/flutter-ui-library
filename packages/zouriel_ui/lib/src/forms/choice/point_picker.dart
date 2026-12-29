import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../core/icon.dart';
import '../../core/interactive.dart';
import '../../theme/theme.dart';

/// A point on a [UiPointPicker]. [x] and [y] are fractions of the picture, 0 to 1.
@immutable
class UiPickerPoint {
  const UiPickerPoint({required this.id, required this.x, required this.y, required this.label, this.icon});

  final String id;
  final double x;
  final double y;

  /// The handle's accessible name.
  final String label;

  /// Shown in the handle instead of its number.
  final UiIconData? icon;

  UiPickerPoint copyWith({double? x, double? y}) => UiPickerPoint(id: id, x: x ?? this.x, y: y ?? this.y, label: label, icon: icon);

  @override
  bool operator ==(Object other) => other is UiPickerPoint && other.id == id && other.x == x && other.y == y && other.label == label && other.icon == icon;
  @override
  int get hashCode => Object.hash(id, x, y, label, icon);
  @override
  String toString() => 'UiPickerPoint($id, $x, $y)';
}

/// How far the pointer must travel before pressing a handle counts as dragging it.
const _slop = 3.0;

/// `ui-point-picker`: places points on a picture. Each point is a round handle: drag it, tap the
/// picture to move the [active] one there, or focus it and use the arrow keys (0.01, with Shift
/// 0.05). A drag that starts on a handle never scrolls the page; a swipe on the picture still does.
///
/// The points are the caller's: keep them in state and update them in [onPointsChanged]. A handle at
/// the very edge keeps its whole touch target inside the picture.
class UiPointPicker extends StatefulWidget {
  const UiPointPicker({
    super.key,
    required this.image,
    required this.points,
    required this.onPointsChanged,
    this.alt = '',
    this.ratio,
    this.maxHeight,
    this.active,
    this.onActiveChanged,
    this.onCommitted,
    this.enabled = true,
    this.path = false,
  }) : assert(ratio == null || ratio > 0),
       assert(maxHeight == null || maxHeight > 0);

  final ImageProvider image;

  /// The picture's text alternative.
  final String alt;

  /// Width / height of the frame; the picture covers it. Null takes the picture's own (4/3 until it loads).
  final double? ratio;

  /// Most height; the frame narrows to keep its ratio.
  final double? maxHeight;
  final List<UiPickerPoint> points;

  /// While dragging, on a tap and on each key press. Null disables the picker.
  final ValueChanged<List<UiPickerPoint>>? onPointsChanged;

  /// Id of the point a tap on the picture moves.
  final String? active;
  final ValueChanged<String>? onActiveChanged;

  /// Once when a drag, tap or key press that moved a point ends.
  final ValueChanged<List<UiPickerPoint>>? onCommitted;
  final bool enabled;

  /// A thin line joining the points in order.
  final bool path;

  @override
  State<UiPointPicker> createState() => _UiPointPickerState();
}

class _UiPointPickerState extends State<UiPointPicker> {
  final GlobalKey _frame = GlobalKey();
  ImageStream? _stream;
  ImageStreamListener? _listener;
  double? _natural;

  /// The last list sent out and not yet come back, so two events in one frame add up.
  List<UiPickerPoint>? _sent;

  bool get _enabled => widget.enabled && widget.onPointsChanged != null;
  List<UiPickerPoint> get _points => _sent ?? widget.points;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(UiPointPicker old) {
    super.didUpdateWidget(old);
    _sent = null;
    if (old.image != widget.image) {
      _natural = null;
      _resolve();
    }
  }

  void _resolve() {
    final stream = widget.image.resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _unlisten();
    _listener = ImageStreamListener((info, synchronous) {
      final ratio = info.image.width / info.image.height;
      info.dispose();
      if (!mounted || ratio == _natural) return;
      if (synchronous) {
        _natural = ratio;
      } else {
        setState(() => _natural = ratio);
      }
    }, onError: (_, _) {});
    _stream = stream..addListener(_listener!);
  }

  void _unlisten() {
    if (_listener != null) _stream?.removeListener(_listener!);
  }

  @override
  void dispose() {
    _unlisten();
    super.dispose();
  }

  UiPickerPoint? _find(String? id) {
    for (final p in _points) {
      if (p.id == id) return p;
    }
    return null;
  }

  RenderBox? get _box => _frame.currentContext?.findRenderObject() as RenderBox?;

  void _activate(String id) {
    if (_enabled && widget.active != id) widget.onActiveChanged?.call(id);
  }

  void _move(String id, double x, double y) {
    final at = _find(id);
    if (at == null || !_enabled) return;
    final nx = x.clamp(0.0, 1.0).toDouble(), ny = y.clamp(0.0, 1.0).toDouble();
    if (at.x == nx && at.y == ny) return;
    final next = [for (final p in _points) p.id == id ? p.copyWith(x: nx, y: ny) : p];
    _sent = next;
    widget.onPointsChanged!(next);
  }

  void _commit(UiPickerPoint from) {
    final now = _find(from.id);
    if (now != null && (now.x != from.x || now.y != from.y)) widget.onCommitted?.call(_points);
  }

  void _tapPicture(TapUpDetails details) {
    final from = _find(widget.active);
    final box = _box;
    if (from == null || box == null || box.size.isEmpty) return;
    _move(from.id, details.localPosition.dx / box.size.width, details.localPosition.dy / box.size.height);
    _commit(from);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final ratio = widget.ratio ?? _natural ?? 4 / 3;
    final radius = BorderRadius.circular(context.uiTheme.config.radius ? t.radius : 0);
    final hit = uiTouchPlatform(context) ? uiMinTouchTarget : 44.0;
    // The active handle is drawn last, on top of any it overlaps.
    final order = [for (var i = 0; i < widget.points.length; i++) i]
      ..sort((a, b) => (widget.points[a].id == widget.active ? 1 : 0) - (widget.points[b].id == widget.active ? 1 : 0));

    return LayoutBuilder(builder: (context, constraints) {
      final most = widget.maxHeight == null ? double.infinity : widget.maxHeight! * ratio;
      var width = math.min(constraints.maxWidth, most);
      if (!width.isFinite) width = 320;
      final size = Size(width, width / ratio);
      return Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: SizedBox.fromSize(
          key: _frame,
          size: size,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: MouseRegion(
                  cursor: _enabled ? SystemMouseCursors.precise : MouseCursor.defer,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    excludeFromSemantics: true,
                    onTapUp: _enabled ? _tapPicture : null,
                    child: ClipRRect(
                      borderRadius: radius,
                      child: Image(
                        image: widget.image,
                        fit: BoxFit.cover,
                        semanticLabel: widget.alt.isEmpty ? null : widget.alt,
                        excludeFromSemantics: widget.alt.isEmpty,
                        errorBuilder: (context, _, _) => ColoredBox(color: t.surfaceSubtle),
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.path && widget.points.length > 1)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _PathPainter([for (final p in widget.points) Offset(p.x, p.y)], t.surfaceRaised, t.primary)),
                  ),
                ),
              for (final i in order) _handle(widget.points[i], i, size, hit),
            ],
          ),
        ),
      );
    });
  }

  Widget _handle(UiPickerPoint p, int index, Size size, double hit) {
    final at = Offset(p.x * size.width, p.y * size.height);
    // The touch target stays inside the picture, where it can be hit; the dot stays on the point.
    final left = (at.dx - hit / 2).clamp(0.0, math.max(0.0, size.width - hit)).toDouble();
    final top = (at.dy - hit / 2).clamp(0.0, math.max(0.0, size.height - hit)).toDouble();
    return Positioned(
      key: ValueKey(p.id),
      left: left,
      top: top,
      width: hit,
      height: hit,
      child: _Handle(
        owner: this,
        point: p,
        number: index + 1,
        active: p.id == widget.active,
        enabled: _enabled,
        centre: at - Offset(left, top),
      ),
    );
  }
}

class _Handle extends StatefulWidget {
  const _Handle({required this.owner, required this.point, required this.number, required this.active, required this.enabled, required this.centre});

  final _UiPointPickerState owner;
  final UiPickerPoint point;
  final int number;
  final bool active;
  final bool enabled;
  final Offset centre;

  @override
  State<_Handle> createState() => _HandleState();
}

class _HandleState extends State<_Handle> {
  late final FocusNode _node = FocusNode(debugLabel: 'UiPointPicker ${widget.point.id}', onKeyEvent: _key);
  bool _ring = false, _pressed = false;
  UiPickerPoint? _dragFrom, _keyFrom;
  Offset _down = Offset.zero, _grab = Offset.zero;
  bool _moved = false;

  _UiPointPickerState get _owner => widget.owner;
  String get _id => widget.point.id;

  static final _steps = {
    LogicalKeyboardKey.arrowLeft: Offset(-1, 0),
    LogicalKeyboardKey.arrowRight: Offset(1, 0),
    LogicalKeyboardKey.arrowUp: Offset(0, -1),
    LogicalKeyboardKey.arrowDown: Offset(0, 1),
  };

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final step = _steps[event.logicalKey];
    if (step != null) {
      if (event is KeyUpEvent) {
        _endKeys();
        return KeyEventResult.handled;
      }
      if (keys.isAltPressed || keys.isControlPressed || keys.isMetaPressed) return KeyEventResult.ignored;
      final p = _owner._find(_id);
      if (p == null) return KeyEventResult.ignored;
      _keyFrom ??= p;
      _owner._activate(_id);
      final by = keys.isShiftPressed ? 0.05 : 0.01;
      // Rounded so repeated steps don't gather floating point dust.
      double to(double v, double d) => d == 0 ? v : ((v + d * by) * 10000).roundToDouble() / 10000;
      _owner._move(_id, to(p.x, step.dx), to(p.y, step.dy));
      setState(() => _ring = true);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.space)) {
      _owner._activate(_id);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _endKeys() {
    final from = _keyFrom;
    _keyFrom = null;
    if (from != null) _owner._commit(from);
  }

  void _start(PointerDownEvent event) {
    final p = _owner._find(_id);
    final box = _owner._box;
    if (p == null || box == null) return;
    _pressed = true;
    _ring = false;
    _node.requestFocus();
    _owner._activate(_id);
    _dragFrom = p;
    _moved = false;
    _down = event.position;
    _grab = box.globalToLocal(event.position) - Offset(p.x * box.size.width, p.y * box.size.height);
    setState(() {});
  }

  void _drag(PointerMoveEvent event) {
    final box = _owner._box;
    if (_dragFrom == null || box == null || box.size.isEmpty || !widget.enabled) return;
    if (!_moved && (event.position - _down).distance < _slop) return;
    _moved = true;
    final to = box.globalToLocal(event.position) - _grab;
    _owner._move(_id, to.dx / box.size.width, to.dy / box.size.height);
  }

  void _end() {
    final from = _dragFrom;
    _dragFrom = null;
    _pressed = false;
    if (from != null) _owner._commit(from);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final p = widget.point;
    final dot = t.sizeMd;
    final ink = !widget.enabled ? t.textMuted : widget.active ? t.primaryContrast : t.text;
    final filled = widget.active && widget.enabled;
    final edge = !widget.enabled ? t.border : filled ? t.primaryContrast : t.textMuted;
    final value = uiFormatString(context.uiStrings.pointPosition, {'x': (p.x * 100).round(), 'y': (p.y * 100).round()});

    final visual = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: widget.centre.dx - dot / 2,
          top: widget.centre.dy - dot / 2,
          width: dot,
          height: dot,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? t.primary : t.surfaceRaised,
              // A dark edge inside a light ring (or the reverse), so it reads over any picture.
              boxShadow: [
                ...t.shadow2,
                if (_ring) ...t.focusRing else BoxShadow(color: filled ? t.primary : t.surfaceRaised, spreadRadius: 2),
              ],
            ),
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: edge, width: 2)),
              child: Center(
                child: p.icon != null
                    ? UiIcon(p.icon!, size: 16, color: ink, strokeWidth: 2)
                    : Text(
                        '${widget.number}',
                        textScaler: TextScaler.noScaling,
                        style: context.uiText.label.copyWith(color: ink, fontSize: t.fontSizeSm, fontWeight: FontWeight.w600, height: 1),
                      ),
              ),
            ),
          ),
        ),
      ],
    );

    return Semantics(
      container: true,
      slider: true,
      label: p.label,
      value: value,
      selected: widget.active,
      enabled: widget.enabled,
      focusable: widget.enabled,
      focused: _node.hasFocus,
      onTap: widget.enabled ? () => _owner._activate(_id) : null,
      child: ExcludeSemantics(
        child: FocusableActionDetector(
          enabled: widget.enabled,
          focusNode: _node,
          mouseCursor: !widget.enabled
              ? MouseCursor.defer
              : _pressed
                  ? SystemMouseCursors.grabbing
                  : SystemMouseCursors.grab,
          onShowFocusHighlight: (v) => setState(() => _ring = v && !_pressed),
          onFocusChange: (v) {
            if (!v) _endKeys();
            setState(() {});
          },
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            gestures: {
              if (widget.enabled)
                _HandleDrag: GestureRecognizerFactoryWithHandlers<_HandleDrag>(
                  () => _HandleDrag(debugOwner: this),
                  (r) => r
                    ..onStart = _start
                    ..onMove = _drag
                    ..onEnd = _end,
                ),
            },
            child: visual,
          ),
        ),
      ),
    );
  }
}

/// Wins the gesture arena the moment a handle is pressed, so no scroll view around it moves.
class _HandleDrag extends OneSequenceGestureRecognizer {
  _HandleDrag({super.debugOwner});

  ValueChanged<PointerDownEvent>? onStart;
  ValueChanged<PointerMoveEvent>? onMove;
  VoidCallback? onEnd;
  int? _pointer;

  @override
  bool isPointerAllowed(PointerDownEvent event) => _pointer == null && event.buttons == kPrimaryButton && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _pointer = event.pointer;
    resolve(GestureDisposition.accepted);
    onStart?.call(event);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event.pointer != _pointer) return;
    if (event is PointerMoveEvent) onMove?.call(event);
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      onEnd?.call();
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void didStopTrackingLastPointer(int pointer) => _pointer = null;

  @override
  String get debugDescription => 'point handle';
}

class _PathPainter extends CustomPainter {
  const _PathPainter(this.points, this.casing, this.line);

  /// Fractions of the frame.
  final List<Offset> points;
  final Color casing;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon([for (final p in points) Offset(p.dx * size.width, p.dy * size.height)], false);
    Paint stroke(Color color, double width) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = color;
    canvas
      ..drawPath(path, stroke(casing, 4))
      ..drawPath(path, stroke(line, 2));
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.casing != casing || old.line != line || !listEquals(old.points, points);
}

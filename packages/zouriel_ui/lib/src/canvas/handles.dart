import 'dart:math' as math;
import 'dart:ui';

/// Which edges a resize handle drags: -1 left/top, 1 right/bottom, 0 untouched.
enum UiHandle {
  nw(-1, -1), n(0, -1), ne(1, -1), e(1, 0), se(1, 1), s(0, 1), sw(-1, 1), w(-1, 0);

  const UiHandle(this.sx, this.sy);
  final int sx, sy;
  bool get corner => sx != 0 && sy != 0;
}

/// A placed handle: [hit], the area that takes the pointer (from the box's top left, in screen px), and [dot],
/// the middle of what is drawn in it.
typedef UiPlacedHandle = ({UiHandle handle, Rect hit, Offset dot});

/// Where everything goes round a box (the web `UiHandleLayout`).
class UiHandleLayout {
  const UiHandleLayout({required this.handles, required this.knob, required this.stem, required this.body, required this.below});
  final List<UiPlacedHandle> handles;

  /// The rotate knob's hit area; it is drawn in its middle.
  final Rect knob;

  /// Length of the line from the box's top edge to the knob.
  final double stem;

  /// What moves the object: the box, and past it when the box is small.
  final Rect body;

  /// How far below the box its handles reach: where the size readout goes.
  final double below;
}

/// Sizes on screen, in px: a mouse's, and a finger's (Android asks for 48 where the web has 44).
const _fine = (hit: 24.0, corner: 4.0, body: 24.0, knobHit: 30.0, knobAt: 23.0);
const _touch = (hit: 48.0, corner: 5.0, body: 48.0, knobHit: 48.0, knobAt: 36.0);

/// Where the handles go around a box that is [w] x [h] px on screen, and what each one's hit area is (the web
/// `uiHandleLayout`, rule for rule).
///
/// The body comes first: a finger's (or a pointer's) worth of it, centred, always belongs to moving the object, and
/// reaches past the box when the box is smaller than that. Handles take what is left inside, up to half their size, and the rest
/// of their hit area grows outwards. A corner's dot sits on the corner until it would cover the body, then moves outside. An
/// edge handle needs a side long enough to keep clear of the corners, or a box long enough in the direction
/// it drags, and goes when its dot no longer fits on the edge. [allEdges] keeps them whatever the size.
UiHandleLayout uiHandleLayout(double w, double h, {required bool touch, bool cornersOnly = false, bool allEdges = false}) {
  final m = touch ? _touch : _fine;
  ({double size, double body, double from, double out}) axis(double size) {
    final room = (size - m.body) / 2;
    return (size: size, body: math.max(0, -room), from: -math.min(room, m.hit / 2), out: math.max(0, m.corner - room));
  }

  final x = axis(w), y = axis(h);
  ({double start, double dot}) along(({double size, double body, double from, double out}) a, int side) {
    if (side == 0) return (start: a.size / 2 - m.hit / 2, dot: a.size / 2);
    if (side < 0) return (start: -a.from - m.hit, dot: -a.out);
    return (start: a.size + a.from, dot: a.size + a.out);
  }

  bool edgeFits(({double size, double body, double from, double out}) side, ({double size, double body, double from, double out}) across) =>
      across.out == 0 && (side.size >= m.hit * 2 || across.size >= m.hit * 3);
  bool shown(UiHandle s) => s.corner || (!cornersOnly && (allEdges || (s.sx == 0 ? edgeFits(x, y) : edgeFits(y, x))));

  final handles = <UiPlacedHandle>[
    for (final s in UiHandle.values)
      if (shown(s))
        () {
          final ax = along(x, s.sx), ay = along(y, s.sy);
          return (handle: s, hit: Rect.fromLTWH(ax.start, ay.start, m.hit, m.hit), dot: Offset(ax.dot, ay.dot));
        }(),
  ];
  // The knob keeps clear of the top handle's hit area under a finger.
  final top = handles.where((p) => p.handle == UiHandle.n).firstOrNull;
  final knobAt = touch && top != null ? math.max(m.knobAt, -top.hit.top + m.knobHit / 2) : m.knobAt + y.out;
  return UiHandleLayout(
    handles: handles,
    knob: Rect.fromCenter(center: Offset(w / 2, -knobAt), width: m.knobHit, height: m.knobHit),
    stem: knobAt,
    body: Rect.fromLTRB(-x.body, -y.body, w + x.body, h + y.body),
    below: y.out > 0 ? y.out + m.corner : 0,
  );
}

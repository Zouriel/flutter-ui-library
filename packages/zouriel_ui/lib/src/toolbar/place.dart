import 'dart:math' as math;
import 'dart:ui';

/// Which side of its anchor a floating toolbar is on; `over` when there was no room beside it.
enum UiToolbarSide { top, bottom, left, right, over }

/// Where a toolbar of [size] goes next to [anchor], inside [bounds] (the web `uiPlaceToolbar`): beside [avoid], such as the frame the
/// design is drawn in, when there is one with room (on the anchor's side first, level with the anchor); else the
/// preferred side ([below] or above), else the opposite one, else beside the anchor (right, then left), centred on it and
/// shifted to stay inside. Only when none of the four has room does it lie over the anchor, against whichever end of the bounds
/// covers less of it.
///
/// [margin] is kept free inside the bounds; [gap] is the distance from the anchor, [gapAbove] when above it.
({Offset offset, UiToolbarSide side}) uiPlaceToolbar(
  Rect anchor,
  Size size,
  Rect bounds, {
  double margin = 8,
  double gap = 12,
  double? gapAbove,
  bool below = false,
  Rect? avoid,
}) {
  final above = gapAbove ?? gap;
  final left = bounds.left + margin, top = bounds.top + margin;
  // A toolbar bigger than its bounds starts at their start.
  final right = math.max(left, bounds.right - margin - size.width);
  final bottom = math.max(top, bounds.bottom - margin - size.height);
  final x = (anchor.center.dx - size.width / 2).clamp(left, right).toDouble();
  final y = (anchor.center.dy - size.height / 2).clamp(top, bottom).toDouble();

  if (avoid != null) {
    // The anchor can stick out of what it is in: clear both.
    final toRight = math.max(avoid.right, anchor.right) + gap;
    final toLeft = math.min(avoid.left, anchor.left) - gap - size.width;
    final beside = {
      if (toRight <= right) UiToolbarSide.right: math.max(toRight, left),
      if (toLeft >= left) UiToolbarSide.left: math.min(toLeft, right),
    };
    if (beside.isNotEmpty) {
      final near = anchor.center.dx < avoid.center.dx ? UiToolbarSide.left : UiToolbarSide.right;
      final side = beside.containsKey(near) ? near : beside.keys.first;
      return (offset: Offset(beside[side]!, y), side: side);
    }
  }

  final topY = anchor.top - above - size.height, bottomY = anchor.bottom + gap;
  // An anchor scrolled past an end leaves plenty of room on the other side of it: stay inside there.
  final fitsTop = topY >= top, fitsBottom = bottomY <= bottom;
  if (fitsTop && !(below && fitsBottom)) return (offset: Offset(x, math.min(topY, bottom)), side: UiToolbarSide.top);
  if (fitsBottom) return (offset: Offset(x, math.max(bottomY, top)), side: UiToolbarSide.bottom);

  final rightX = anchor.right + gap;
  if (rightX <= right) return (offset: Offset(math.max(rightX, left), y), side: UiToolbarSide.right);
  final leftX = anchor.left - gap - size.width;
  if (leftX >= left) return (offset: Offset(math.min(leftX, right), y), side: UiToolbarSide.left);

  double covered(double at) => math.max(0, math.min(at + size.height, anchor.bottom) - math.max(at, anchor.top));
  final (near, far) = below ? (bottom, top) : (top, bottom);
  return (offset: Offset(x, covered(far) < covered(near) ? far : near), side: UiToolbarSide.over);
}

/// How many of [sizes], in order, fit in [room] px with [gap] between them; when they don't all fit, a More button
/// of [more] px has to fit after them too. [alwaysMore]: it is there anyway.
int uiFitCount(List<double> sizes, double room, double more, {double gap = 0, bool alwaysMore = false}) {
  final total = sizes.fold(0.0, (sum, s) => sum + s) + gap * math.max(0, sizes.length - 1);
  if (total + (alwaysMore ? more + (sizes.isNotEmpty ? gap : 0) : 0) <= room + 0.5) return sizes.length;
  var used = more;
  var n = 0;
  for (final s in sizes) {
    if (used + gap + s > room + 0.5) break;
    used += gap + s;
    n++;
  }
  return n;
}

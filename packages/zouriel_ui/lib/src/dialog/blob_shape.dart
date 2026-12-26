import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Where a blob toast's pill sits over its card: flush with a side, or in the middle.
enum UiBlobSide { left, center, right }

/// The numbers a blob toast's outline is built from, the web `UiBlobGeometry`.
///
/// [progress] 0 is the pill alone; 1 is the pill as a tab on a [width] x [bodyHeight] card, with a
/// concave join where the tab's sides meet the card's shoulders. In between the card grows out of
/// the pill's lower half. Above 1 (a spring overshooting) only the card's bottom edge moves.
@immutable
class UiBlobGeometry {
  const UiBlobGeometry({
    required this.width,
    required this.pillWidth,
    required this.pillHeight,
    required this.bodyHeight,
    this.side = UiBlobSide.center,
    this.progress = 1,
    this.radius = 20,
    this.fillet = 14,
  });

  /// Width of the card, and of the box the pill is placed in.
  final double width;
  final double pillWidth;
  final double pillHeight;

  /// Height of the card below the pill when fully open.
  final double bodyHeight;
  final UiBlobSide side;
  final double progress;

  /// Corner radius of the card.
  final double radius;

  /// Radius of the concave join between tab and card.
  final double fillet;

  @override
  bool operator ==(Object other) =>
      other is UiBlobGeometry &&
      other.width == width &&
      other.pillWidth == pillWidth &&
      other.pillHeight == pillHeight &&
      other.bodyHeight == bodyHeight &&
      other.side == side &&
      other.progress == progress &&
      other.radius == radius &&
      other.fillet == fillet;

  @override
  int get hashCode => Object.hash(width, pillWidth, pillHeight, bodyHeight, side, progress, radius, fillet);
}

/// One closed piece of the outline, the web `UiBlobPiece`: a rounded rectangle ([radius] > 0), a
/// plain one, or (with [filletSide]) the sliver that rounds the inside corner at [rect]'s top left,
/// its size the fillet radius, with the card running left (-1) or right (1) from it.
@immutable
class UiBlobPiece {
  const UiBlobPiece.rrect(this.rect, this.radius) : filletSide = 0;
  const UiBlobPiece.rect(this.rect)
      : radius = 0,
        filletSide = 0;

  /// The inside corner at ([x], [y]), rounded with radius [r].
  UiBlobPiece.fillet(double x, double y, double r, this.filletSide)
      : rect = Rect.fromLTWH(x, y, r, r),
        radius = r;

  final Rect rect;
  final double radius;
  final int filletSide;

  bool get isFillet => filletSide != 0;

  @override
  bool operator ==(Object other) => other is UiBlobPiece && other.rect == rect && other.radius == radius && other.filletSide == filletSide;

  @override
  int get hashCode => Object.hash(rect, radius, filletSide);

  @override
  String toString() => isFillet
      ? 'fillet(${rect.left}, ${rect.top}, r $radius, side $filletSide)'
      : '${radius > 0 ? 'rrect' : 'rect'}(${rect.left}, ${rect.top}, ${rect.right}, ${rect.bottom}${radius > 0 ? ', r $radius' : ''})';
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

/// The pieces whose union is the blob, the web `uiBlobPieces`. The first is always the pill.
List<UiBlobPiece> uiBlobPieces(UiBlobGeometry g) {
  final w = g.width, ph = g.pillHeight, h = g.bodyHeight;
  final pw = math.min(g.pillWidth, w);
  final p = math.max(0.0, g.progress);
  final pc = math.min(1.0, p);
  final rp = ph / 2;
  final x0 = switch (g.side) { UiBlobSide.left => 0.0, UiBlobSide.right => w - pw, UiBlobSide.center => (w - pw) / 2 };
  final xr = x0 + pw;
  final pieces = [UiBlobPiece.rrect(Rect.fromLTRB(x0, 0, xr, ph), rp)];
  if (p <= 0 || h <= 0) return pieces;

  // The card: from the flat part of the pill's lower half out to the full box.
  final cx = (x0 + xr) / 2;
  final l = _lerp(math.min(x0 + rp, cx), 0, pc);
  final r = _lerp(math.max(xr - rp, cx), w, pc);
  final t = _lerp(rp, ph, pc);
  final b = ph + h * p;
  final rb = math.max(0.0, [g.radius, (b - t) / 2, (r - l) / 2].reduce(math.min));
  pieces.add(UiBlobPiece.rrect(Rect.fromLTRB(l, t, r, b), rb));

  // The neck squares off the pill's lower half down to the card, one half per side.
  for (final side in const [-1, 1]) {
    final pillEdge = side < 0 ? x0 : xr;
    final cardEdge = side < 0 ? l : r;
    final flush = side < 0 ? x0 < 0.5 : w - xr < 0.5;
    if (flush) {
      // The tab's side runs straight into the card's: cover the card's rounded corner too.
      pieces.add(UiBlobPiece.rect(Rect.fromLTRB(math.min(cx, cardEdge), rp, math.max(cx, cardEdge), t + rb)));
      continue;
    }
    final shoulder = (cardEdge - pillEdge) * side;
    // Never past the flat part of the card's top edge.
    final neckEdge = side < 0 ? math.max(pillEdge, cardEdge + rb) : math.min(pillEdge, cardEdge - rb);
    if ((neckEdge - cx) * side > 0 && t > rp) {
      pieces.add(UiBlobPiece.rect(Rect.fromLTRB(math.min(cx, neckEdge), rp, math.max(cx, neckEdge), t)));
    }
    final f = [g.fillet, t - rp, shoulder - rb].reduce(math.min);
    if (f > 0.05) pieces.add(UiBlobPiece.fillet(pillEdge, t, f, side));
  }
  return pieces;
}

/// The blob as one [Path], every piece drawn clockwise so they add up (the web `uiBlobPath`).
Path uiBlobPath(UiBlobGeometry g) {
  final path = Path();
  for (final s in uiBlobPieces(g)) {
    if (s.isFillet) {
      final x = s.rect.left, y = s.rect.top, r = s.radius;
      if (s.filletSide < 0) {
        path
          ..moveTo(x, y - r)
          ..lineTo(x, y)
          ..lineTo(x - r, y)
          ..arcToPoint(Offset(x, y - r), radius: Radius.circular(r), clockwise: false)
          ..close();
      } else {
        path
          ..moveTo(x + r, y)
          ..lineTo(x, y)
          ..lineTo(x, y - r)
          ..arcToPoint(Offset(x + r, y), radius: Radius.circular(r), clockwise: false)
          ..close();
      }
    } else if (s.radius > 0) {
      path.addRRect(RRect.fromRectAndRadius(s.rect, Radius.circular(s.radius)));
    } else {
      path.addRect(s.rect);
    }
  }
  return path;
}

/// The blob grown upwards out of a bar, the web `UiBlobRiseGeometry`: the bar, a neck that rises from
/// one button, and a card on top of it, as one outline. Same join, corners and spring as the toast;
/// [progress] 0 is the bar alone.
///
/// Coordinates start at the bar's top left corner, so the card is at negative y, and at negative x
/// too when it is wider than the bar on that side.
@immutable
class UiBlobRiseGeometry {
  const UiBlobRiseGeometry({
    required this.barWidth,
    required this.barHeight,
    required this.barRadius,
    required this.neckLeft,
    required this.neckRight,
    required this.cardLeft,
    required this.cardRight,
    required this.cardHeight,
    required this.gap,
    this.progress = 1,
    this.radius = 20,
    this.fillet = 14,
  });

  final double barWidth;
  final double barHeight;

  /// Corner radius of the bar; capped at half its height, as CSS does.
  final double barRadius;

  /// The neck's sides when open: the part of the button the card stands on.
  final double neckLeft;
  final double neckRight;

  /// The card's sides when open. They hold the neck between them.
  final double cardLeft;
  final double cardRight;
  final double cardHeight;

  /// Space between the bar and the card, crossed by the neck.
  final double gap;
  final double progress;

  /// Corner radius of the card.
  final double radius;

  /// Radius of the concave joins, bar to neck and neck to card.
  final double fillet;

  List<double> get _all => [barWidth, barHeight, barRadius, neckLeft, neckRight, cardLeft, cardRight, cardHeight, gap, progress, radius, fillet];

  @override
  bool operator ==(Object other) {
    if (other is! UiBlobRiseGeometry) return false;
    final a = _all, b = other._all;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(_all);
}

/// One step of the outline: a line to ([x], [y]) (the first is a move), or an arc of [radius] when it
/// is above 0, [clockwise] false for the concave joins.
@immutable
class UiBlobStep {
  const UiBlobStep(this.x, this.y, {this.radius = 0, this.clockwise = true});
  final double x;
  final double y;
  final double radius;
  final bool clockwise;

  bool get isArc => radius > 0;

  @override
  String toString() => isArc ? 'arc($x, $y, r $radius${clockwise ? '' : ', concave'})' : 'line($x, $y)';
}

/// What [uiBlobRise] works out: the outline, clockwise and closed, and the card as it is now, for
/// clipping what stands on it.
@immutable
class UiBlobRise {
  const UiBlobRise(this.steps, this.card, this.cardRadius);
  final List<UiBlobStep> steps;
  final Rect card;
  final double cardRadius;

  Path get path {
    final p = Path()..moveTo(steps.first.x, steps.first.y);
    for (final s in steps.skip(1)) {
      if (s.isArc) {
        p.arcToPoint(Offset(s.x, s.y), radius: Radius.circular(s.radius), clockwise: s.clockwise);
      } else {
        p.lineTo(s.x, s.y);
      }
    }
    return p..close();
  }
}

/// The outline of a bar with a card growing up out of one of its buttons, the web `uiBlobRise`.
UiBlobRise uiBlobRise(UiBlobRiseGeometry g) {
  final w = g.barWidth, h = g.barHeight, fillet = g.fillet;
  final br = math.max(0.0, [g.barRadius, w / 2, h / 2].reduce(math.min));
  final p = math.max(0.0, g.progress);
  final pc = math.min(1.0, p);
  // The neck starts narrower than the button and swells to it.
  final mid = (g.neckLeft + g.neckRight) / 2;
  final half = ((g.neckRight - g.neckLeft) / 2) * _lerp(0.6, 1, pc);
  final nl = mid - half, nr = mid + half;
  // A card that ends flush with the neck keeps to it all the way, so there is never a step between them.
  final l = g.cardLeft >= g.neckLeft ? nl : _lerp(nl, math.min(g.cardLeft, nl), pc);
  final r = g.cardRight <= g.neckRight ? nr : _lerp(nr, math.max(g.cardRight, nr), pc);
  final top = -(g.gap + g.cardHeight) * p;
  final bottom = -g.gap * pc;
  final rt = math.max(0.0, [g.radius, (r - l) / 2, (bottom - top) * 0.6].reduce(math.min));
  final rb = math.max(0.0, [g.radius, (r - l) / 2, (bottom - top) * 0.4].reduce(math.min));

  // One side, in distances outwards from the neck and inwards from the bar's own edge `e`.
  ({double corner, double upper, double f, double rise, double touchX, double touchY, bool over}) side(double shoulder, double e) {
    final join = math.min(fillet, -bottom / 2);
    // Too narrow a shoulder for the corner and the join: both shrink together.
    final k = rb + join > 0 ? math.min(1.0, shoulder / (rb + join)) : 0.0;
    final flush = shoulder < 0.5;
    final corner = flush ? 0.0 : rb * k;
    final upper = flush ? 0.0 : join * k;
    final f = math.max(0.0, math.min(fillet, flush ? -top - rt : -bottom - upper));
    // The lower join touches the bar's flat top, or its rounded corner when the neck stands over it.
    final cx = e - f;
    if (cx >= br || f <= 0) {
      final y = f > 0 || e >= br ? 0.0 : br - math.sqrt(br * br - (br - e) * (br - e));
      return (corner: corner, upper: upper, f: f, rise: f, touchX: cx, touchY: y, over: cx < br);
    }
    final cy = br - math.sqrt(math.max(0, (br + f) * (br + f) - (br - cx) * (br - cx)));
    final s = br / (br + f);
    return (corner: corner, upper: upper, f: f, rise: -cy, touchX: br + (cx - br) * s, touchY: br + (cy - br) * s, over: true);
  }

  final steps = <UiBlobStep>[UiBlobStep(0, br)];
  void line(double x, double y) => steps.add(UiBlobStep(x, y));
  void arc(double x, double y, double radius, [bool clockwise = true]) =>
      steps.add(radius < 0.01 ? UiBlobStep(x, y) : UiBlobStep(x, y, radius: radius, clockwise: clockwise));

  if (p <= 0 || g.cardHeight <= 0) {
    arc(br, 0, br);
    line(w - br, 0);
    arc(w, br, br);
  } else {
    final a = side(nl - l, nl), b = side(r - nr, w - nr);
    if (a.over) {
      arc(a.touchX, a.touchY, br);
    } else {
      arc(br, 0, br);
      line(a.touchX, 0);
    }
    arc(nl, a.f > 0 ? -a.rise : a.touchY, a.f, false);
    line(nl, bottom + a.upper);
    arc(nl - a.upper, bottom, a.upper, false);
    line(l + a.corner, bottom);
    arc(l, bottom - a.corner, a.corner);
    line(l, top + rt);
    arc(l + rt, top, rt);
    line(r - rt, top);
    arc(r, top + rt, rt);
    line(r, bottom - b.corner);
    arc(r - b.corner, bottom, b.corner);
    line(nr + b.upper, bottom);
    arc(nr, bottom + b.upper, b.upper, false);
    line(nr, b.f > 0 ? -b.rise : b.touchY);
    arc(w - b.touchX, b.touchY, b.f, false);
    if (!b.over) line(w - br, 0);
    arc(w, br, br);
  }
  line(w, h - br);
  arc(w - br, h, br);
  line(br, h);
  arc(0, h - br, br);
  return UiBlobRise(steps, Rect.fromLTRB(l, top, r, bottom), rt);
}

/// A status colour moved to where it reads on the inverted surface a blob toast sits on: the same
/// hue and strength of colour as [tone], at a lightness 80% of the way to [page]'s (in OKLab, as the
/// web does with `oklch(from color-mix(in oklab, ...))`).
Color uiBlobTone(Color tone, Color page) {
  final a = _oklab(tone), b = _oklab(page);
  return _fromOklab(a.$1 * 0.2 + b.$1 * 0.8, a.$2, a.$3, tone.a);
}

double _toLinear(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _fromLinear(double c) => c <= 0.0031308 ? c * 12.92 : 1.055 * math.pow(c, 1 / 2.4) - 0.055;
double _cbrt(double v) => v < 0 ? -math.pow(-v, 1 / 3).toDouble() : math.pow(v, 1 / 3).toDouble();

(double, double, double) _oklab(Color c) {
  final r = _toLinear(c.r), g = _toLinear(c.g), b = _toLinear(c.b);
  final l = _cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  return (
    0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
    1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
    0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s,
  );
}

Color _fromOklab(double lightness, double a, double b, double alpha) {
  final l = math.pow(lightness + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
  final m = math.pow(lightness - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
  final s = math.pow(lightness - 0.0894841775 * a - 1.2914855480 * b, 3).toDouble();
  double ch(double v) => _fromLinear(v).clamp(0.0, 1.0);
  return Color.from(
    alpha: alpha,
    red: ch(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    green: ch(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    blue: ch(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  );
}

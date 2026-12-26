import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

/// The upward blob's outline, checked with the web `blob-rise.spec` numbers: a 366 wide floating pill,
/// the middle one of five buttons.
UiBlobRiseGeometry _g({double p = 1, double barRadius = 999, double neckLeft = 153, double neckRight = 213, double cardLeft = 63, double cardRight = 303}) => UiBlobRiseGeometry(
    barWidth: 366, barHeight: 56, barRadius: barRadius, neckLeft: neckLeft, neckRight: neckRight, cardLeft: cardLeft, cardRight: cardRight, cardHeight: 128, gap: 18, progress: p);

void main() {
  group('uiBlobRise (the web blob-rise.spec)', () {
    test('is the bar alone at 0', () {
      final rise = uiBlobRise(_g(p: 0));
      expect(rise.steps.map((s) => (s.x, s.y)), [(0, 28), (28, 0), (338, 0), (366, 28), (366, 28), (338, 56), (28, 56), (0, 28)]);
      expect(rise.path.getBounds(), const Rect.fromLTRB(0, 0, 366, 56));
    });

    test('joins bar, neck and card with concave corners when open', () {
      final rise = uiBlobRise(_g());
      expect(rise.card, const Rect.fromLTRB(63, -146, 303, -18));
      expect(rise.cardRadius, 20);
      final arcs = rise.steps.where((s) => s.isArc);
      expect(arcs.where((a) => !a.clockwise), hasLength(4));
      expect(arcs.where((a) => a.clockwise), hasLength(8));
      expect(rise.steps.skip(2).take(5).map((s) => (s.x, s.y)), [(144, 0), (153, -9), (153, -9), (144, -18), (83, -18)]);
      // Inside the neck and the card, outside beside the neck and in the joins' corners.
      final path = rise.path;
      expect(path.contains(const Offset(183, -9)), isTrue);
      expect(path.contains(const Offset(70, -80)), isTrue);
      expect(path.contains(const Offset(120, -9)), isFalse);
      expect(path.contains(const Offset(151.5, -1.5)), isTrue);
      expect(path.contains(const Offset(146, -6)), isFalse);
    });

    test('swells from the button, and overshoots upwards only', () {
      var last = 0.0;
      for (var p = 0.02; p <= 1; p += 0.02) {
        final card = uiBlobRise(_g(p: p)).card;
        expect(card.left, greaterThanOrEqualTo(63));
        expect(card.width, greaterThan(last));
        expect(card.height, greaterThan(0));
        last = card.width;
      }
      final over = uiBlobRise(_g(p: 1.05)).card;
      expect(over.top, closeTo(-153.3, 0.001));
      expect((over.left, over.right, over.bottom), (63, 303, -18));
    });

    test('meets the rounded end of a pill where the first button stands over it', () {
      final steps = uiBlobRise(_g(neckLeft: 7, neckRight: 67, cardLeft: 0, cardRight: 240)).steps;
      final touch = steps[1];
      expect((Offset(touch.x, touch.y) - const Offset(28, 28)).distance, closeTo(28, 1e-6));
      expect(touch.x, lessThan(7));
      expect(touch.y, greaterThan(0));
      final last = uiBlobRise(_g(neckLeft: 299, neckRight: 359, cardLeft: 126, cardRight: 366)).steps;
      expect(last.any((s) => (s.x - (366 - touch.x)).abs() < 1e-6 && (s.y - touch.y).abs() < 1e-6), isTrue);
    });

    test('a card flush with its neck has no step beside it on the way', () {
      for (final p in [0.2, 0.5, 0.7, 0.9, 1.0]) {
        final rise = uiBlobRise(_g(p: p, neckLeft: 0, neckRight: 67, cardLeft: 0, cardRight: 240));
        // Up the left side: the card's own side is the neck's.
        expect(rise.steps.where((s) => s.y < -2 && s.y > rise.card.top + rise.cardRadius + 0.01 && s.x < 30).map((s) => s.x).toSet(), {rise.card.left}, reason: '$p');
      }
    });

    test('has no gaps, spikes or NaN at any moment, position or bar', () {
      for (final r in [0.0, 12.0, 28.0, 999.0]) {
        for (final at in [0, 73, 146, 219, 292]) {
          for (var p = 0.0; p <= 1.06; p += 0.05) {
            final mid = at + 36.6;
            final left = (mid - 120).clamp(0.0, 126.0);
            final steps = uiBlobRise(_g(p: p, barRadius: r, neckLeft: math.max(mid - 30, left), neckRight: math.min(mid + 30, left + 240), cardLeft: left, cardRight: left + 240)).steps;
            for (var i = 1; i < steps.length; i++) {
              final s = steps[i];
              expect(s.x.isFinite && s.y.isFinite, isTrue);
              if (s.isArc) expect((Offset(s.x, s.y) - Offset(steps[i - 1].x, steps[i - 1].y)).distance, lessThanOrEqualTo(2 * s.radius + 0.01));
            }
          }
        }
      }
    });
  });
}

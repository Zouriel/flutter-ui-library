import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

const _bounds = Rect.fromLTWH(0, 0, 1000, 700);
const _size = Size(200, 42);
Rect _r(double x, double y, double w, double h) => Rect.fromLTWH(x, y, w, h);

void main() {
  group('uiPlaceToolbar', () {
    test('sits above, centred; below when there is no room above', () {
      expect(uiPlaceToolbar(_r(400, 300, 100, 50), _size, _bounds), (offset: const Offset(350, 246), side: UiToolbarSide.top));
      expect(uiPlaceToolbar(_r(400, 30, 100, 50), _size, _bounds), (offset: const Offset(350, 92), side: UiToolbarSide.bottom));
      expect(uiPlaceToolbar(_r(400, 300, 100, 50), _size, _bounds, gapAbove: 50).offset.dy, 208);
      expect(uiPlaceToolbar(_r(400, 300, 100, 50), _size, _bounds, below: true).side, UiToolbarSide.bottom);
      expect(uiPlaceToolbar(_r(400, 640, 100, 50), _size, _bounds, below: true).side, UiToolbarSide.top);
    });

    test('goes beside something too tall to go above or below, and over it only when there is nowhere else', () {
      var at = uiPlaceToolbar(_r(100, 10, 300, 680), _size, _bounds);
      expect((at.offset.dx, at.side), (412, UiToolbarSide.right));
      at = uiPlaceToolbar(_r(600, 10, 390, 680), _size, _bounds);
      expect((at.offset.dx, at.side), (388, UiToolbarSide.left));
      expect(uiPlaceToolbar(_r(10, 10, 980, 680), _size, _bounds), (offset: const Offset(400, 8), side: UiToolbarSide.over));
      at = uiPlaceToolbar(_r(10, -200, 980, 880), _size, _bounds);
      expect((at.offset.dy, at.side), (650, UiToolbarSide.over));
    });

    test('beside the frame, level with the object, on the side the object is nearer to', () {
      final avoid = _r(300, 0, 400, 700);
      const column = Size(42, 200);
      expect(uiPlaceToolbar(_r(600, 300, 50, 50), column, _bounds, avoid: avoid), (offset: const Offset(712, 225), side: UiToolbarSide.right));
      expect(uiPlaceToolbar(_r(320, 10, 50, 50), column, _bounds, avoid: avoid), (offset: const Offset(246, 8), side: UiToolbarSide.left));
      final far = uiPlaceToolbar(_r(20, 300, 50, 50), column, _bounds, avoid: _r(10, 0, 400, 700));
      expect((far.offset.dx, far.side), (422, UiToolbarSide.right));
      expect(uiPlaceToolbar(_r(400, 300, 100, 50), _size, _bounds, avoid: _r(20, 0, 960, 700)).side, UiToolbarSide.top);
      final out = uiPlaceToolbar(_r(600, 300, 200, 50), column, _bounds, avoid: avoid);
      expect((out.offset.dx, out.side), (812, UiToolbarSide.right));
    });

    test('is always inside the bounds, and never over the anchor unless it says so', () {
      for (final avoid in [null, _r(300, 40, 400, 620)]) {
        for (var x = -300.0; x <= 1200; x += 75) {
          for (var y = -300.0; y <= 900; y += 75) {
            for (final (w, h) in const [(6.0, 6.0), (200.0, 60.0), (900.0, 40.0), (60.0, 650.0), (980.0, 680.0)]) {
              final anchor = _r(x, y, w, h);
              final at = uiPlaceToolbar(anchor, _size, _bounds, avoid: avoid);
              final bar = at.offset & _size;
              expect(_bounds.deflate(7.99).expandToInclude(bar), _bounds.deflate(7.99), reason: '$anchor $at');
              if (at.side != UiToolbarSide.over) expect(bar.overlaps(anchor), isFalse, reason: '$anchor $at');
            }
          }
        }
      }
    });
  });

  test('uiFitCount keeps everything that fits, and leaves room for More when something does not', () {
    expect(uiFitCount([30, 30, 30], 94, 30, gap: 2), 3);
    expect(uiFitCount([30, 30, 30], 93, 30, gap: 2), 1);
    expect(uiFitCount([30, 30, 30], 94, 30, gap: 2, alwaysMore: true), 2);
    expect(uiFitCount([30], 10, 30, gap: 2), 0);
  });
}

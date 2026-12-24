import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

List<String> _ids(UiHandleLayout l) => [for (final p in l.handles) p.handle.name]..sort();
UiPlacedHandle _corner(UiHandleLayout l, UiHandle h) => l.handles.firstWhere((p) => p.handle == h);

/// A stage drawn [zoom] times its size, as a canvas does it, with one box on it.
class _Zoomed extends StatefulWidget {
  const _Zoomed({required this.zoom, required this.box});
  final double zoom;
  final UiBox box;

  @override
  State<_Zoomed> createState() => _ZoomedState();
}

class _ZoomedState extends State<_Zoomed> {
  late UiBox box = widget.box;
  final modes = <UiTransformMode>[];

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 390,
        height: 600,
        child: Stack(children: [
          Positioned(
            left: 0,
            top: 0,
            width: 390,
            height: 600,
            child: Transform.scale(
              scale: widget.zoom,
              alignment: Alignment.topLeft,
              child: Stack(clipBehavior: Clip.none, children: [
                UiTransformBox(
                  box: box,
                  minSize: 1,
                  pointerScale: widget.zoom,
                  onTransformStart: modes.add,
                  onTransform: (b) => setState(() => box = b),
                ),
              ]),
            ),
          ),
        ]),
      );
}

void main() {
  group('uiHandleLayout', () {
    test('a roomy box has eight handles, centred on its corners and edges', () {
      for (final touch in [false, true]) {
        final l = uiHandleLayout(300, 200, touch: touch);
        expect(_ids(l), ['e', 'n', 'ne', 'nw', 's', 'se', 'sw', 'w']);
        final se = _corner(l, UiHandle.se);
        expect(se.dot, const Offset(300, 200));
        expect(se.hit.width, touch ? 48 : 24);
        expect(l.body, const Rect.fromLTWH(0, 0, 300, 200));
      }
    });

    test('edge handles go first, then the corners move outside', () {
      final mid = uiHandleLayout(60, 60, touch: true);
      expect(_ids(mid), ['ne', 'nw', 'se', 'sw']);
      expect(_corner(mid, UiHandle.nw).dot.dx, closeTo(0, 1e-6));
      for (final touch in [false, true]) {
        final l = uiHandleLayout(6, 6, touch: touch);
        expect(_ids(l), ['ne', 'nw', 'se', 'sw']);
        expect(_corner(l, UiHandle.nw).dot.dx, lessThan(touch ? -20 : -10));
        expect(l.below, greaterThan(0));
      }
    });

    test('a line keeps the handles at its two ends', () {
      expect(_ids(uiHandleLayout(300, 6, touch: true)), ['e', 'ne', 'nw', 'se', 'sw', 'w']);
      expect(_ids(uiHandleLayout(6, 300, touch: false)), ['n', 'ne', 'nw', 's', 'se', 'sw']);
      expect(_ids(uiHandleLayout(300, 6, touch: true, cornersOnly: true)), ['ne', 'nw', 'se', 'sw']);
    });

    test('no hit area ever takes the middle of the box from the body, or overlaps another handle', () {
      const sizes = [2.0, 6.0, 14.0, 24.0, 30.0, 44.0, 48.0, 50.0, 58.0, 72.0, 90.0, 96.0, 144.0, 200.0, 500.0];
      bool overlaps(Rect a, Rect b) => a.deflate(1e-6).overlaps(b.deflate(1e-6));
      for (final touch in [false, true]) {
        final keep = touch ? 48.0 : 24.0;
        for (final w in sizes) {
          for (final h in sizes) {
            final l = uiHandleLayout(w, h, touch: touch);
            final middle = Rect.fromCenter(center: Offset(w / 2, h / 2), width: keep, height: keep);
            expect(l.body.expandToInclude(middle), l.body, reason: '$w x $h body');
            for (final hit in [l.knob, for (final p in l.handles) p.hit]) {
              expect(overlaps(hit, middle), isFalse, reason: '$w x $h $touch');
            }
            for (final p in l.handles) {
              expect(p.hit.inflate(1e-6).contains(p.dot), isTrue, reason: 'the dot can be pressed');
              for (final q in l.handles) {
                if (p.handle != q.handle) expect(overlaps(p.hit, q.hit), isFalse, reason: '$w x $h ${p.handle} ${q.handle}');
              }
              if (touch) expect(overlaps(p.hit, l.knob), isFalse, reason: '$w x $h knob ${p.handle}');
            }
          }
        }
      }
    });
  });

  group('UiTransformBox on a scaled stage', () {
    for (final zoom in [0.5, 1.0, 3.0, 8.0]) {
      testWidgets('at $zoom: handles, line and knob keep their size on screen, and a 6 x 6 object moves', (tester) async {
        final at = Offset(150 / zoom, 200 / zoom);
        await pumpUi(tester, _Zoomed(zoom: zoom, box: UiBox(x: at.dx, y: at.dy, w: 6, h: 6)));
        Rect rect(String k) => tester.getRect(find.byKey(Key('ui-transform-$k')));
        expect(rect('nw').width, closeTo(48, 1e-3));
        expect(rect('nw-dot').width, closeTo(10, 1e-3));
        expect(rect('rotate').width, closeTo(48, 1e-3));
        expect(rect('body').width, closeTo(6 * zoom < 48 ? 48 : 6 * zoom, 1e-3));
        // A finger on the middle of it moves it, and by what the finger moved.
        final g = await tester.startGesture(Offset(150 + 3 * zoom, 200 + 3 * zoom), kind: PointerDeviceKind.touch);
        await g.moveBy(const Offset(20, 0));
        await g.moveBy(const Offset(20, 0));
        await g.up();
        await tester.pump();
        final s = tester.state<_ZoomedState>(find.byType(_Zoomed));
        expect(s.modes, [UiTransformMode.move]);
        expect(s.box.x, closeTo(at.dx + 40 / zoom, 1e-6));
        expect(s.box.w, 6);
      });

      testWidgets('at $zoom: a corner of a small box can be pressed and resizes it', (tester) async {
        await pumpUi(tester, _Zoomed(zoom: zoom, box: UiBox(x: 80 / zoom, y: 200 / zoom, w: 6, h: 6)));
        final g = await tester.startGesture(tester.getCenter(find.byKey(const Key('ui-transform-se'))), kind: PointerDeviceKind.touch);
        await g.moveBy(const Offset(40, 40));
        await tester.pump();
        await g.up();
        final s = tester.state<_ZoomedState>(find.byType(_Zoomed));
        expect(s.modes, [UiTransformMode.resize]);
        expect(s.box.w, closeTo(6 + 40 / zoom, 1e-6));
      });
    }

    testWidgets('keeps the handles there when a resize began, and lets them go after', (tester) async {
      await pumpUi(tester, const _Zoomed(zoom: 1, box: UiBox(x: 60, y: 200, w: 200, h: 100)));
      final e = find.byKey(const Key('ui-transform-e')), n = find.byKey(const Key('ui-transform-n'));
      final g = await tester.startGesture(tester.getCenter(e), kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(-150, 0));
      await tester.pump();
      expect(n, findsOneWidget);
      expect(e, findsOneWidget);
      await g.up();
      await tester.pump();
      expect(tester.state<_ZoomedState>(find.byType(_Zoomed)).box.w, 50);
      expect(n, findsNothing);
    });
  });
}

import 'dart:ui' show GestureSettings;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// A 100 x 50 path drawn at half size, turned a quarter, with its middle at (100, 60) of a stage drawn [zoom] times its size.
const _box = UiBox(x: 75, y: 47.5, w: 50, h: 25, rotate: 90);

class _Host extends StatefulWidget {
  const _Host({super.key, this.zoom = 1, this.mode = UiPathEditorMode.points, this.items, this.selectedId = 'a', this.controller, this.big = false});
  final double zoom;
  final UiPathEditorMode mode;
  final List<UiPathItem>? items;
  final String? selectedId;

  /// Puts the stage in a canvas that pans and pinches.
  final UiCanvasViewportController? controller;
  final bool big;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late List<UiPathItem> items = widget.items ?? [UiPathItem(id: 'a', contours: [widget.big ? rectContour(0, 0, 100, 100) : rectContour(0, 0, 100, 50)])];
  late String? selectedId = widget.selectedId;
  UiPointRef? point;
  List<UiPointRef> points = const [];
  final previews = <List<UiPathItem>?>[];
  final changes = <List<UiPathItem>>[];
  final strokes = <UiInkStroke>[];
  final empties = <Offset>[];
  int pen = 0;

  @override
  Widget build(BuildContext context) {
    final editor = UiPathEditor(
      box: _box,
      pointerScale: widget.zoom,
      width: 100,
      height: 50,
      items: items,
      mode: widget.mode,
      brush: const UiBrush(size: 4),
      selectedId: selectedId,
      onSelectedIdChanged: (v) => setState(() => selectedId = v),
      selectedPoint: point,
      onSelectedPointChanged: (v) => setState(() => point = v),
      selectedPoints: points,
      onSelectedPointsChanged: (v) => setState(() => points = v),
      onItemsPreview: previews.add,
      onItemsChanged: (v) => setState(() {
        changes.add(v);
        items = v;
      }),
      onStroke: strokes.add,
      onEmptyTap: empties.add,
      onPenCountChanged: (n) => pen = n,
    );
    if (widget.controller != null) {
      return SizedBox(
        width: 390,
        height: 600,
        child: UiCanvasViewport(controller: widget.controller, contentWidth: 390, contentHeight: 600, padding: 0, maxZoom: 8, controls: false, child: SizedBox(width: 390, height: 600, child: editor)),
      );
    }
    return SizedBox(
      width: 390,
      height: 600,
      child: Transform.scale(
        scale: widget.zoom,
        alignment: Alignment.topLeft,
        child: OverflowBox(alignment: Alignment.topLeft, minWidth: 390, maxWidth: 390, minHeight: 600, maxHeight: 600, child: editor),
      ),
    );
  }
}

_HostState _host(WidgetTester tester) => tester.state<_HostState>(find.byType(_Host));

/// Where a path point is on screen: half size, a quarter turn about the middle, times the zoom.
Offset _at(double x, double y, [double zoom = 1]) => Offset(100 - (y - 25) / 2, 60 + (x - 50) / 2) * zoom;

void main() {
  for (final zoom in [0.5, 1.0, 3.0]) {
    testWidgets('drags a point where the finger goes on a turned stage drawn at $zoom, live and once at the end', (tester) async {
      await pumpUi(tester, _Host(zoom: zoom));
      final g = await tester.startGesture(_at(100, 50, zoom), kind: PointerDeviceKind.touch);
      await g.moveTo(_at(130, 80, zoom));
      final s = _host(tester);
      expect(s.previews, hasLength(1));
      expect(s.changes, isEmpty);
      await g.moveTo(_at(140, 70, zoom));
      await g.up();
      expect(s.changes, hasLength(1));
      final p = s.changes.single.single.contours.single.points[2];
      expect(p.x, closeTo(140, 1e-3));
      expect(p.y, closeTo(70, 1e-3));
      expect(s.previews.last!.single.contours.single.points[2], p);
    });
  }

  testWidgets('a press between two crowded points takes the nearer one', (tester) async {
    // 8 units apart is 4px on screen; the later point is drawn on top.
    await pumpUi(tester, const _Host(items: [UiPathItem(id: 'a', contours: [UiPathContour(points: [UiPathPoint(40, 20), UiPathPoint(48, 20)])])]));
    await tester.tapAt(_at(41, 20));
    expect(_host(tester).point, const UiPointRef(0, 0));
    await tester.tapAt(_at(47, 20));
    expect(_host(tester).point, const UiPointRef(0, 1));
  });

  testWidgets('a second finger drops the gesture and says so', (tester) async {
    await pumpUi(tester, const _Host());
    final a = await tester.startGesture(_at(100, 50), pointer: 1, kind: PointerDeviceKind.touch);
    await a.moveTo(_at(140, 80));
    final s = _host(tester);
    expect(s.previews.last, isNotNull);
    final b = await tester.startGesture(_at(0, 0), pointer: 2, kind: PointerDeviceKind.touch);
    expect(s.previews.last, isNull);
    await a.moveTo(_at(180, 90));
    await a.up();
    await b.up();
    expect(s.changes, isEmpty);
  });

  testWidgets('a pinch in pen mode takes back the corner its first finger placed', (tester) async {
    await pumpUi(tester, const _Host(mode: UiPathEditorMode.pen, selectedId: null));
    await tester.tapAt(_at(10, 10));
    expect(_host(tester).pen, 1);
    final a = await tester.startGesture(_at(80, 10), pointer: 1, kind: PointerDeviceKind.touch);
    expect(_host(tester).pen, 2);
    final b = await tester.startGesture(_at(90, 90), pointer: 2, kind: PointerDeviceKind.touch);
    expect(_host(tester).pen, 1);
    await a.up();
    await b.up();
  });

  group('over a canvas', () {
    Future<UiCanvasViewportController> pump(WidgetTester tester, {UiPathEditorMode mode = UiPathEditorMode.points}) async {
      final c = UiCanvasViewportController();
      addTearDown(c.dispose);
      tester.view.gestureSettings = GestureSettings(physicalTouchSlop: 8 * tester.view.devicePixelRatio);
      await pumpUi(tester, _Host(controller: c, mode: mode));
      expect(c.view, const UiViewportView());
      return c;
    }

    testWidgets('a drag on nothing pans it; a drag on a point does not', (tester) async {
      final c = await pump(tester);
      var g = await tester.startGesture(const Offset(300, 400), kind: PointerDeviceKind.touch);
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(10, 5));
      }
      await g.up();
      await tester.pump();
      final panned = c.view;
      expect(panned.x, greaterThan(30));
      expect(_host(tester).changes, isEmpty);

      g = await tester.startGesture(c.worldToLocal(_at(100, 50)), kind: PointerDeviceKind.touch);
      for (var i = 0; i < 6; i++) {
        await g.moveBy(const Offset(10, 5));
      }
      await g.up();
      await tester.pump();
      expect(c.view, panned);
      expect(_host(tester).changes, hasLength(1));
    });

    for (final mode in [UiPathEditorMode.points, UiPathEditorMode.draw, UiPathEditorMode.pen]) {
      testWidgets('two fingers zoom it in $mode, wherever the first one landed', (tester) async {
        final c = await pump(tester, mode: mode);
        final a = await tester.startGesture(_at(100, 50), pointer: 1, kind: PointerDeviceKind.touch);
        // Resting, as a real finger does before the second lands.
        await tester.pump(const Duration(milliseconds: 80));
        final b = await tester.startGesture(_at(100, 50) + const Offset(80, 0), pointer: 2, kind: PointerDeviceKind.touch);
        for (var i = 0; i < 8; i++) {
          await b.moveBy(const Offset(12, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await a.up();
        await b.up();
        await tester.pump();
        expect(c.view.zoom, greaterThan(1.5));
        expect(_host(tester).changes, isEmpty);
        expect(_host(tester).strokes, isEmpty);
      });
    }

    testWidgets('the wheel is the canvas\'s', (tester) async {
      final c = await pump(tester);
      final p = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(p.hover(const Offset(100, 60)));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendEventToBinding(p.scroll(const Offset(0, -200)));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(c.view.zoom, greaterThan(1.2));
    });
  });

  testWidgets('a tap on nothing is reported, in points and objects modes', (tester) async {
    for (final mode in [UiPathEditorMode.points, UiPathEditorMode.objects]) {
      await pumpUi(tester, _Host(key: ValueKey(mode), mode: mode, big: true));
      await tester.tapAt(const Offset(300, 400));
      expect(_host(tester).empties, [const Offset(300, 400)]);
      // Inside the shape, away from its points and edges.
      await tester.tapAt(_at(50, 45), kind: PointerDeviceKind.mouse);
      expect(_host(tester).empties, hasLength(1));
    }
  });

  testWidgets('draws and pens in the path\'s own units', (tester) async {
    await pumpUi(tester, const _Host(mode: UiPathEditorMode.draw));
    final g = await tester.startGesture(_at(10, 10), kind: PointerDeviceKind.mouse);
    await g.moveTo(_at(60, 40));
    await g.up();
    final samples = _host(tester).strokes.single.samples;
    expect(samples.first.x, closeTo(10, 1e-3));
    expect(samples.last.x, closeTo(60, 1e-3));
    expect(samples.last.y, closeTo(40, 1e-3));
  });

  testWidgets('a tiny shape in objects mode is dragged from around it too, and its corners clear it', (tester) async {
    Future<_HostState> drag(Offset by) async {
      await pumpUi(tester, _Host(key: UniqueKey(), mode: UiPathEditorMode.objects, items: [UiPathItem(id: 'a', contours: [rectContour(40, 20, 8, 8)])]));
      // 4px on screen, its middle at (44, 24).
      final g = await tester.startGesture(_at(44, 24) + by, kind: PointerDeviceKind.touch);
      await g.moveBy(const Offset(0, 20));
      await g.up();
      return _host(tester);
    }

    var after = pathBounds((await drag(const Offset(15, 0))).items.single.contours)!;
    expect(after.width, closeTo(8, 1e-6));
    expect(after.left, closeTo(80, 1e-3));
    // Further out is a corner: it changes size.
    after = pathBounds((await drag(const Offset(30, 30))).items.single.contours)!;
    expect(after.width, isNot(closeTo(8, 0.5)));
  });

  testWidgets('golden: in place on a turned box, points and objects', (tester) async {
    await expectThemedGolden(tester, 'path_editor_in_place', height: 260, (context) {
      final t = context.ui;
      final items = [UiPathItem(id: 'a', contours: [rectContour(0, 0, 100, 60)]), UiPathItem(id: 'b', contours: [rectContour(130, 20, 10, 10)])];
      Widget one(UiPathEditorMode mode, String id, UiBox box) => Expanded(
            child: Stack(fit: StackFit.expand, children: [
              ColoredBox(color: t.surfaceSubtle),
              UiPathEditor(box: box, width: 140, height: 60, items: items, mode: mode, selectedId: id, selectedPoints: const [UiPointRef(0, 1)]),
            ]),
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 8, children: [
        one(UiPathEditorMode.points, 'a', const UiBox(x: 90, y: 24, w: 140, h: 60, rotate: -10)),
        one(UiPathEditorMode.objects, 'b', const UiBox(x: 90, y: 30, w: 140, h: 60)),
      ]);
    });
  });
}

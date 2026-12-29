import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

class _TestImage extends ImageProvider<_TestImage> {
  const _TestImage(this.image);
  final ui.Image image;

  @override
  Future<_TestImage> obtainKey(ImageConfiguration configuration) => SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(_TestImage key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(SynchronousFuture(ImageInfo(image: image.clone())));
}

const _start = [
  UiPickerPoint(id: 'a', x: 0.25, y: 0.5, label: 'Door'),
  UiPickerPoint(id: 'b', x: 0.75, y: 0.5, label: 'Window', icon: HugeIcons.strokeRoundedHome01),
];

class _Log {
  List<UiPickerPoint> points = _start;
  String? active;
  bool enabled = true;
  int changes = 0;
  final commits = <List<UiPickerPoint>>[];
  late StateSetter redraw;
  UiPickerPoint at(String id) => points.firstWhere((p) => p.id == id);
}

Widget _picker(_Log log, ImageProvider image, {double? ratio = 2, double? maxHeight, bool path = false}) => StatefulBuilder(
      builder: (context, setState) {
        log.redraw = setState;
        return UiPointPicker(
          image: image,
          alt: 'Plan',
          ratio: ratio,
          maxHeight: maxHeight,
          path: path,
          enabled: log.enabled,
          points: log.points,
          active: log.active,
          onPointsChanged: (v) => setState(() {
            log.points = v;
            log.changes++;
          }),
          onActiveChanged: (v) => setState(() => log.active = v),
          onCommitted: log.commits.add,
        );
      },
    );

void main() {
  late ui.Image image;

  setUpAll(() async => image = await createTestImage(width: 300, height: 100));

  // 300 wide at ratio 2: 300 x 150, centred on a 390 wide phone.
  Future<_Log> pump(WidgetTester tester, {double? ratio = 2, double? maxHeight, bool path = false, _Log? log}) async {
    final l = log ?? _Log();
    await pumpUi(tester, SizedBox(width: 300, child: _picker(l, _TestImage(image), ratio: ratio, maxHeight: maxHeight, path: path)));
    return l;
  }

  Offset onPicture(WidgetTester tester, double x, double y) {
    final r = tester.getRect(find.byType(Image));
    return r.topLeft + Offset(r.width * x, r.height * y);
  }

  testWidgets('shows numbers and icons on the points, at the given ratio', (tester) async {
    await pump(tester);
    expect(tester.getSize(find.byType(Image)), const Size(300, 150));
    expect(find.text('1'), findsOneWidget);
    expect(find.text('2'), findsNothing);
    expect(find.byType(UiIcon), findsOneWidget);
    expect(tester.getCenter(find.text('1')), onPicture(tester, 0.25, 0.5));
  });

  testWidgets('takes the picture\'s own ratio, and narrows to the max height', (tester) async {
    await pump(tester, ratio: null);
    expect(tester.getSize(find.byType(Image)), const Size(300, 100));
    await pump(tester, maxHeight: 100);
    expect(tester.getSize(find.byType(Image)), const Size(200, 100));
  });

  testWidgets('drags a handle, emitting while it moves and committing once', (tester) async {
    final log = await pump(tester);
    // Pressed 6px right of the point: the grab offset is kept, so nothing jumps.
    final g = await tester.startGesture(onPicture(tester, 0.25, 0.5) + const Offset(6, 0));
    await tester.pump();
    expect(log.active, 'a');
    expect(log.changes, 0);
    await g.moveBy(const Offset(60, 30));
    await tester.pump();
    expect(log.at('a').x, closeTo(0.45, 1e-9));
    expect(log.at('a').y, closeTo(0.7, 1e-9));
    await g.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(log.at('a').x, closeTo(0.55, 1e-9));
    expect(log.commits, isEmpty);
    await g.up();
    await tester.pump();
    expect(log.commits, hasLength(1));
    expect(log.commits.single.first.x, closeTo(0.55, 1e-9));
    expect(log.at('b'), _start[1]);
  });

  testWidgets('clamps to the picture, and a cancelled drag still commits', (tester) async {
    final log = await pump(tester);
    final g = await tester.startGesture(onPicture(tester, 0.25, 0.5));
    await g.moveBy(const Offset(900, -900));
    await g.cancel();
    await tester.pump();
    expect((log.at('a').x, log.at('a').y), (1.0, 0.0));
    expect(log.commits, hasLength(1));
  });

  testWidgets('a handle in a corner keeps a full touch target', (tester) async {
    final log = _Log()..points = const [UiPickerPoint(id: 'a', x: 1, y: 1, label: 'Corner')];
    await pump(tester, log: log);
    // 40px in from the corner is still the handle's 48px target.
    await tester.tapAt(onPicture(tester, 1, 1) - const Offset(40, 40));
    await tester.pump();
    expect(log.active, 'a');
    expect(log.changes, 0);
  });

  testWidgets('a tap on the picture moves the active point, and nothing without one', (tester) async {
    final log = await pump(tester);
    await tester.tapAt(onPicture(tester, 0.5, 0.2));
    await tester.pump();
    expect(log.points, _start);
    await tester.tapAt(onPicture(tester, 0.75, 0.5));
    await tester.pump();
    expect(log.active, 'b');
    expect(log.commits, isEmpty);
    await tester.tapAt(onPicture(tester, 0.5, 0.2));
    await tester.pump();
    expect(log.at('b').x, closeTo(0.5, 1e-9));
    expect(log.at('b').y, closeTo(0.2, 1e-9));
    expect(log.at('a'), _start[0]);
    expect(log.commits, hasLength(1));
  });

  testWidgets('arrows move the focused handle, 0.05 with Shift, committing once per press', (tester) async {
    final log = await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(log.at('a').x, 0.27);
    expect(log.active, 'a');
    expect(log.commits, isEmpty);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
    expect(log.commits, hasLength(1));
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    // Two presses with no frame between them add up.
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(log.at('a').x, 0.22);
    expect(log.at('a').y, 0.47);
    expect(log.commits, hasLength(5));
  });

  testWidgets('does nothing while disabled', (tester) async {
    final log = _Log()
      ..enabled = false
      ..active = 'a';
    await pump(tester, log: log);
    await tester.drag(find.text('1'), const Offset(60, 30), warnIfMissed: false);
    await tester.tapAt(onPicture(tester, 0.5, 0.2));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(log.points, _start);
    expect(log.commits, isEmpty);
  });

  testWidgets('each handle is named, with where it is, in the app language', (tester) async {
    final semantics = tester.ensureSemantics();
    final log = await pump(tester);
    final data = tester.getSemantics(find.bySemanticsLabel('Door')).getSemanticsData();
    expect(data.value, '25% across, 50% down');
    expect(data.flagsCollection.isSlider, isTrue);
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    expect(find.bySemanticsLabel('Plan'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    log.active = 'a';
    log.redraw(() {});
    await tester.pump();
    semantics.dispose();
  });

  testWidgets('speaks Dhivehi', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(UiApp(config: const UiConfig(strings: UiStrings.dv), home: Center(child: SizedBox(width: 300, child: _picker(_Log(), _TestImage(image))))));
    expect(tester.getSemantics(find.bySemanticsLabel('Door')).value, uiFormatString(UiStrings.dv.pointPosition, {'x': 25, 'y': 50}));
    semantics.dispose();
  });

  group('inside a scrolling panel, with a phone\'s touch slop', () {
    Future<(_Log, ScrollController)> scrolling(WidgetTester tester, {bool enabled = true}) async {
      tester.view.gestureSettings = ui.GestureSettings(physicalTouchSlop: 8 * tester.view.devicePixelRatio);
      final log = _Log()
        ..active = 'b'
        ..enabled = enabled;
      final scroll = ScrollController();
      addTearDown(scroll.dispose);
      await pumpUi(
        tester,
        ListView(controller: scroll, padding: const EdgeInsets.all(40), children: [_picker(log, _TestImage(image)), const SizedBox(height: 2000)]),
      );
      return (log, scroll);
    }

    Future<void> swipe(WidgetTester tester, Offset from, Offset by) async {
      final g = await tester.startGesture(from);
      for (var i = 0; i < 10; i++) {
        await g.moveBy(by / 10);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await g.up();
      await tester.pumpAndSettle();
    }

    testWidgets('a drag from a handle never scrolls', (tester) async {
      final (log, scroll) = await scrolling(tester);
      await swipe(tester, onPicture(tester, 0.25, 0.5), const Offset(0, -60));
      expect(scroll.offset, 0);
      expect(log.at('a').y, lessThan(0.2));
      expect(log.commits, hasLength(1));
      // Held still first, then moved.
      final g = await tester.startGesture(onPicture(tester, 0.75, 0.5));
      await tester.pump(const Duration(milliseconds: 700));
      await g.moveBy(const Offset(0, -10));
      await g.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, 0);
      expect(log.at('b').y, lessThan(0.5));
    });

    testWidgets('a swipe on the picture scrolls and moves no point; a tap moves it', (tester) async {
      final (log, scroll) = await scrolling(tester);
      await swipe(tester, onPicture(tester, 0.5, 0.8), const Offset(0, -80));
      expect(scroll.offset, greaterThan(0));
      expect(log.points, _start);
      expect(log.commits, isEmpty);
      await tester.tapAt(onPicture(tester, 0.5, 0.8));
      await tester.pump();
      expect(log.at('b').y, closeTo(0.8, 1e-6));
    });

    testWidgets('disabled handles let the panel scroll', (tester) async {
      final (log, scroll) = await scrolling(tester, enabled: false);
      await swipe(tester, onPicture(tester, 0.25, 0.5), const Offset(0, -80));
      expect(scroll.offset, greaterThan(0));
      expect(log.points, _start);
    });
  });

  testWidgets('golden', (tester) async {
    // Half white, half black: the handles have to read over both.
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..drawRect(const Rect.fromLTWH(0, 0, 100, 100), Paint()..color = const Color(0xffffffff))
      ..drawRect(const Rect.fromLTWH(100, 0, 100, 100), Paint()..color = const Color(0xff000000));
    final halves = (await tester.runAsync(() => recorder.endRecording().toImage(200, 100)))!;
    await expectThemedGolden(
      tester,
      'point_picker',
      (context) => Column(
        spacing: 16,
        children: [
          for (final enabled in [true, false])
            UiPointPicker(
              image: _TestImage(halves),
              ratio: 2,
              path: true,
              enabled: enabled,
              active: 'b',
              onPointsChanged: (_) {},
              points: const [..._start, UiPickerPoint(id: 'c', x: 1, y: 0, label: 'Corner')],
            ),
        ],
      ),
      height: 440,
    );
  });
}

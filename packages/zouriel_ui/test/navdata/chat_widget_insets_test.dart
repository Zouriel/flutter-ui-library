import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

const _window = Size(900, 700);
final _ring = find.byKey(const ValueKey('ui-chat-launcher-ring'));
const _panelTitle = 'Helper';

/// The widget over a window-sized stack, rebuilt through [setState] so a test can change it.
class _Host {
  UiChatInsets insets = const UiChatInsets();
  UiChatLauncherSize size = UiChatLauncherSize.md;
  UiChatLauncher launcher = UiChatLauncher.floating;
  bool open = false;
  bool busy = false;
  final moved = <Offset>[];
  int lines = 1;
  int dismissed = 0;
  final outside = FocusNode(debugLabel: 'outside');
  late StateSetter _set;

  Future<void> pump(WidgetTester tester, {Size window = _window, bool reducedMotion = false}) async {
    tester.view.physicalSize = window * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    addTearDown(outside.dispose);
    await tester.pumpWidget(UiApp(
      theme: UiThemeName.dark,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reducedMotion),
          child: StatefulBuilder(builder: (context, set) {
            _set = set;
            return Stack(children: [
              Positioned(left: 0, top: 0, child: Focus(focusNode: outside, child: const SizedBox(width: 10, height: 10))),
              UiChatWidget(
                insets: insets,
                size: size,
                launcher: launcher,
                open: open,
                busy: busy,
                title: _panelTitle,
                onOpenChanged: (v) => set(() => open = v),
                onPositionChanged: moved.add,
                onDismissed: () => dismissed++,
                footer: const UiChatComposer(),
                child: lines == 1 ? const Text('Hello') : Column(children: [for (var i = 0; i < lines; i++) SizedBox(height: 40, child: Text('line $i'))]),
              ),
            ]);
          }),
        ),
      ),
    ));
  }

  Future<void> resize(WidgetTester tester, Size window) async {
    tester.view.physicalSize = window * tester.view.devicePixelRatio;
    await tester.pumpAndSettle();
  }

  Future<void> change(WidgetTester tester, VoidCallback fn) async {
    _set(fn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
  }
}

/// The drawn circle (or pill) of the launcher, without its touch padding.
Rect _launcher(WidgetTester tester) => tester.getRect(find
    .byWidgetPredicate((w) =>
        w is Container &&
        w.decoration is BoxDecoration &&
        (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
        (w.decoration! as BoxDecoration).boxShadow != null)
    .last);

Rect _panel(WidgetTester tester) =>
    tester.getRect(find.byWidgetPredicate((w) => w is Semantics && w.properties.label == _panelTitle && w.properties.scopesRoute == true));

void main() {
  test('UiChatInsets has value equality', () {
    expect(const UiChatInsets(), const UiChatInsets());
    // ignore: prefer_const_constructors
    expect(UiChatInsets(top: 1, bottom: 2, side: 3), const UiChatInsets(top: 1, bottom: 2, side: 3));
    // ignore: prefer_const_constructors
    expect(UiChatInsets(bottom: 2).hashCode, const UiChatInsets(bottom: 2).hashCode);
    expect(const UiChatInsets(bottom: 2), isNot(const UiChatInsets(side: 2)));
  });

  testWidgets('the defaults keep the geometry from before', (tester) async {
    final host = _Host();
    await host.pump(tester);
    expect(_launcher(tester), const Rect.fromLTWH(900 - 24 - 64, 700 - 24 - 64, 64, 64));
    await host.change(tester, () => host.open = true);
    // 380 x (700 - 140), 12 above the launcher.
    expect(_panel(tester), const Rect.fromLTRB(900 - 24 - 380, 612 - 12 - 560, 876, 600));

    await host.change(tester, () {
      host.open = false;
      host.launcher = UiChatLauncher.draggable;
    });
    expect(_launcher(tester), const Rect.fromLTWH(900 - 80, 700 - 80, 64, 64));
    await host.change(tester, () => host.open = true);
    expect(_panel(tester), const Rect.fromLTRB(900 - 80 - 12 - 380, 684 - 560, 808, 684));
  });

  testWidgets('docked: bottom replaces the gap, side moves the docked side, the panel shrinks to fit under top', (tester) async {
    final host = _Host()..insets = const UiChatInsets(bottom: 300, side: 40);
    await host.pump(tester);
    expect(_launcher(tester), const Rect.fromLTWH(900 - 40 - 64, 700 - 300 - 64, 64, 64));
    await host.change(tester, () => host.open = true);
    var panel = _panel(tester);
    expect(panel.top, 16);
    expect(panel.bottom, _launcher(tester).top - 12);
    expect(panel.right, 860);

    await host.change(tester, () => host.insets = const UiChatInsets(top: 100));
    panel = _panel(tester);
    expect(panel.top, 100);
    expect(panel.bottom, _launcher(tester).top - 12);

    // Too little room for its header and footer: still between the two, with no overflow.
    await host.change(tester, () => host.insets = const UiChatInsets(top: 200, bottom: 340));
    panel = _panel(tester);
    expect(panel.top, greaterThanOrEqualTo(200));
    expect(panel.bottom, lessThanOrEqualTo(_launcher(tester).top));
    expect(tester.takeException(), isNull);
  });

  testWidgets('docked: the safe area adds to a given bottom inset', (tester) async {
    tester.view.padding = FakeViewPadding(bottom: 30 * tester.view.devicePixelRatio);
    final host = _Host()..insets = const UiChatInsets(bottom: 100);
    await host.pump(tester);
    expect(_launcher(tester).bottom, 700 - 130);
  });

  testWidgets('draggable: insets move the head and give it back, without storing the moved place', (tester) async {
    final host = _Host()..launcher = UiChatLauncher.draggable;
    await host.pump(tester);
    // Left there by the person: left side, low down.
    await tester.timedDragFrom(_launcher(tester).center, const Offset(-800, -60), const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final left = _launcher(tester);
    expect(left.left, 16);
    expect(left.top, inInclusiveRange(520, 600));
    expect(host.moved, [left.topLeft]);

    await host.change(tester, () => host.insets = const UiChatInsets(bottom: 300, side: 30));
    expect(_launcher(tester), const Rect.fromLTWH(30, 700 - 300 - 64, 64, 64));
    await host.change(tester, () => host.open = true);
    final panel = _panel(tester);
    expect(panel.bottom, lessThanOrEqualTo(400));
    expect(panel.top, greaterThanOrEqualTo(16));
    expect(panel.left, 30 + 64 + 12);

    await host.change(tester, () {
      host.open = false;
      host.insets = const UiChatInsets();
    });
    expect(_launcher(tester), left);
    expect(host.moved, hasLength(1));
  });

  testWidgets('draggable: drag limits and snapping use the insets', (tester) async {
    final host = _Host()
      ..launcher = UiChatLauncher.draggable
      ..insets = const UiChatInsets(top: 100, bottom: 200, side: 40);
    await host.pump(tester);
    expect(_launcher(tester), const Rect.fromLTWH(900 - 40 - 64, 700 - 200 - 64, 64, 64));

    final gesture = await tester.startGesture(_launcher(tester).center);
    await gesture.moveBy(const Offset(-30, -30));
    await gesture.moveBy(const Offset(-2000, -2000));
    await tester.pump();
    expect(_launcher(tester).topLeft, const Offset(32, 92));
    await gesture.moveBy(const Offset(4000, 4000));
    await tester.pump();
    expect(_launcher(tester).bottomRight, const Offset(900 - 32, 700 - 192));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(host.moved.single, const Offset(900 - 40 - 64, 700 - 200 - 64));
  });

  testWidgets('draggable: the drop target rises with a bottom inset', (tester) async {
    final host = _Host()
      ..launcher = UiChatLauncher.draggable
      ..insets = const UiChatInsets(bottom: 250);
    await host.pump(tester);
    final from = _launcher(tester).center;
    await tester.timedDragFrom(from, Offset(450, 700 - 56 - 234) - from, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(host.dismissed, 1);
  });

  testWidgets('draggable: the head stays on its side when the window changes size', (tester) async {
    final host = _Host()..launcher = UiChatLauncher.draggable;
    await host.pump(tester);
    expect(_launcher(tester).right, 884);
    await host.resize(tester, const Size(1200, 700));
    expect(_launcher(tester).right, 1184);
    await host.resize(tester, const Size(700, 700));
    expect(_launcher(tester).right, 684);

    // The same once the person has put it somewhere.
    await tester.timedDragFrom(_launcher(tester).center, const Offset(0, -200), const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await host.resize(tester, const Size(1000, 700));
    expect(_launcher(tester).right, 984);
  });

  for (final window in const [Size(900, 700), Size(390, 700)]) {
    testWidgets('the log stays at its end as its height changes, unless scrolled up (${window.width.round()})', (tester) async {
      final host = _Host()..lines = 40;
      await host.pump(tester, window: window);
      await host.change(tester, () => host.open = true);
      final log = tester.state<ScrollableState>(find.ancestor(of: find.text('line 0'), matching: find.byType(Scrollable)).first).position;
      double fromEnd() => log.maxScrollExtent - log.pixels;
      expect(fromEnd(), 0);
      final tall = log.viewportDimension;

      // The window gets shorter.
      await host.resize(tester, Size(window.width, 450));
      expect(log.viewportDimension, lessThan(tall));
      expect(fromEnd(), 0);
      await host.resize(tester, window);
      expect(fromEnd(), 0);

      // The composer grows.
      await tester.enterText(find.byType(EditableText), 'a\nb\nc\nd');
      await tester.pumpAndSettle();
      expect(log.viewportDimension, lessThan(tall));
      expect(fromEnd(), 0);
      await tester.enterText(find.byType(EditableText), '');
      await tester.pumpAndSettle();

      // Within 48 of the end still counts as reading the newest.
      log.jumpTo(log.maxScrollExtent - 48);
      await host.resize(tester, Size(window.width, 450));
      expect(fromEnd(), 0);
      await host.resize(tester, window);

      // Further up, the person stays where they are.
      log.jumpTo(log.maxScrollExtent - 200);
      final at = log.pixels;
      await host.resize(tester, Size(window.width, 450));
      expect(log.pixels, at);
      await tester.enterText(find.byType(EditableText), 'a\nb\nc');
      await tester.pumpAndSettle();
      expect(log.pixels, at);
    });
  }

  testWidgets('size sm: a 52px bubble with a 26 icon, docked and dragged', (tester) async {
    final host = _Host()..size = UiChatLauncherSize.sm;
    await host.pump(tester);
    expect(_launcher(tester), const Rect.fromLTWH(900 - 24 - 52, 700 - 24 - 52, 52, 52));
    expect(tester.widget<UiIcon>(find.byType(UiIcon)).size, 26);
    await host.change(tester, () => host.open = true);
    expect(_panel(tester).bottom, _launcher(tester).top - 12);

    await host.change(tester, () {
      host.open = false;
      host.launcher = UiChatLauncher.draggable;
    });
    expect(_launcher(tester), const Rect.fromLTWH(900 - 68, 700 - 68, 52, 52));
    await host.change(tester, () => host.open = true);
    expect(_panel(tester).right, 900 - 68 - 12);
  });

  testWidgets('busy: a turning ring outside the closed launcher, named, not hit, stopped after', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = _Host();
    await host.pump(tester);
    expect(_ring, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);

    await host.change(tester, () => host.busy = true);
    expect(tester.getRect(_ring), _launcher(tester).inflate(5.5));
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.bySemanticsLabel('Open the assistant, Working'), findsOneWidget);
    expect(_ring, paints..arc(strokeWidth: 2.5, sweepAngle: 1.5707963267948966));
    final turn = tester.widget<RotationTransition>(find.descendant(of: _ring, matching: find.byType(RotationTransition))).turns;
    final before = turn.value;
    await tester.pump(const Duration(milliseconds: 550));
    expect((turn.value - before) % 1, closeTo(0.5, 0.01));
    // A corner of the launcher's box: inside the ring's box, outside the round button.
    expect(tester.hitTestOnBinding(_launcher(tester).topLeft + const Offset(2, 2)).path.map((e) => e.target),
        isNot(contains(tester.renderObject(find.descendant(of: _ring, matching: find.byType(CustomPaint))))));

    // Open: no ring, the plain name, nothing left ticking.
    await host.change(tester, () => host.open = true);
    await tester.pumpAndSettle();
    expect(_ring, findsNothing);
    expect(find.bySemanticsLabel('Open the assistant'), findsOneWidget);

    await host.change(tester, () {
      host.open = false;
      host.busy = false;
    });
    await tester.pumpAndSettle();
    expect(_ring, findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
    semantics.dispose();
  });

  testWidgets('busy: a full still ring with reduced motion', (tester) async {
    final host = _Host()..busy = true;
    await host.pump(tester, reducedMotion: true);
    await tester.pumpAndSettle();
    expect(_ring, paints..circle(strokeWidth: 2.5));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('busy: the hover pill carries the ring around its icon', (tester) async {
    final host = _Host()
      ..busy = true
      ..launcher = UiChatLauncher.hover;
    await host.pump(tester);
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getSize(_ring), const Size(58, 58));
  });

  testWidgets('Escape closes the panel only with focus inside the widget', (tester) async {
    for (final launcher in [UiChatLauncher.floating, UiChatLauncher.draggable]) {
      final host = _Host()..launcher = launcher;
      await tester.pumpWidget(const SizedBox());
      await host.pump(tester);
      await host.change(tester, () => host.open = true);

      host.outside.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(host.open, isTrue, reason: '$launcher: focus is outside');

      // In the panel.
      await tester.tap(find.byType(EditableText));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(host.open, isFalse, reason: '$launcher: focus was in the panel');

      // On the launcher (where closing leaves the focus), with the panel open again.
      final onLauncher = FocusManager.instance.primaryFocus!;
      expect(onLauncher.debugLabel, 'chat launcher');
      await host.change(tester, () => host.open = true);
      onLauncher.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(host.open, isFalse, reason: '$launcher: focus was on the launcher');
    }
  });
}

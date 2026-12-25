import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

const _long = 'Your building permit was approved this morning. Bring the original site plan and your ID card to '
    'the counter on Hithadhoo before Thursday to collect it, or ask for it to be delivered.';

class _Host {
  bool open = false;
  UiChatLauncher launcher = UiChatLauncher.floating;
  UiChatPosition position = UiChatPosition.end;
  UiChatInsets insets = const UiChatInsets();
  String? teaser;
  String? preview;
  Object? previewId;
  Duration duration = const Duration(seconds: 6);
  final closed = <UiChatPreviewCloseReason>[];
  late StateSetter _set;

  Future<void> pump(WidgetTester tester, {Size window = const Size(900, 700), bool still = false, TextDirection dir = TextDirection.ltr}) async {
    tester.view.physicalSize = window * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UiApp(
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: still),
          child: Directionality(
            textDirection: dir,
            child: StatefulBuilder(builder: (context, set) {
              _set = set;
              return Stack(children: [
                UiChatWidget(
                  open: open,
                  onOpenChanged: (v) => set(() => open = v),
                  launcher: launcher,
                  position: position,
                  insets: insets,
                  teaser: teaser,
                  unread: 2,
                  launcherLabel: 'Open chat',
                  preview: preview,
                  previewId: previewId,
                  previewDuration: duration,
                  // Rebuilds the app, so it must never be called during a build.
                  onPreviewClosed: (r) => set(() => closed.add(r)),
                  child: const Text('Log'),
                ),
              ]);
            }),
          ),
        ),
      ),
    ));
  }

  /// Changes it and lets the entrance finish: 400ms of the preview's time.
  Future<void> change(WidgetTester tester, VoidCallback fn) async {
    _set(fn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

final _bubble = find.byKey(const ValueKey('ui-chat-preview'));
final _badge = find.text('2');
final _launcherFinder = find.byWidgetPredicate((w) => w is UiInteractive && w.semanticLabel == 'Open chat');
final _close = find.byWidgetPredicate((w) => w is UiInteractive && w.semanticLabel == 'Dismiss the message');
Rect _launcher(WidgetTester tester) => tester.getRect(_launcherFinder);
Rect _box(WidgetTester tester) => tester.getRect(_bubble);

/// Time passes in frames; one long pump would skip the fade that starts inside it.
Future<void> _pass(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms; i += 100) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows a new message in place of the badge, then leaves the badge', (tester) async {
    final host = _Host();
    await host.pump(tester);
    expect(_bubble, findsNothing);
    expect(_badge, findsOneWidget);
    await host.change(tester, () => host.preview = '  Your permit is ready  ');
    expect(find.text('Your permit is ready'), findsOneWidget);
    expect(_badge, findsNothing);
    await _pass(tester, 5400);
    expect(_badge, findsNothing);
    expect(host.closed, isEmpty);
    await _pass(tester, 300);
    // The badge comes in while the bubble is still fading.
    expect(_badge, findsOneWidget);
    expect(host.closed, [UiChatPreviewCloseReason.timeout]);
    await tester.pumpAndSettle();
    expect(_bubble, findsNothing);
  });

  testWidgets('previewDuration is kept to, and zero keeps it until it is dismissed', (tester) async {
    final host = _Host()
      ..preview = 'One'
      ..duration = const Duration(seconds: 1);
    await host.pump(tester);
    expect(find.text('One'), findsOneWidget, reason: 'a first text shows too');
    await _pass(tester, 1500);
    expect(_bubble, findsNothing);
    await host.change(tester, () {
      host.duration = Duration.zero;
      host.preview = 'Two';
    });
    await _pass(tester, 20000);
    expect(find.text('Two'), findsOneWidget);
  });

  testWidgets('the same words show again for a new previewId or after null, not on a plain rebuild', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () {
      host.preview = 'Hi';
      host.previewId = 1;
    });
    expect(_bubble, findsOneWidget);
    await _pass(tester, 7000);
    await host.change(tester, () {});
    expect(_bubble, findsNothing);
    await host.change(tester, () => host.previewId = 2);
    expect(_bubble, findsOneWidget);
    await _pass(tester, 7000);
    await host.change(tester, () => host.preview = null);
    await host.change(tester, () => host.preview = 'Hi');
    expect(_bubble, findsOneWidget);
  });

  testWidgets('null takes it away without onPreviewClosed', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.preview = 'One');
    await host.change(tester, () => host.preview = null);
    expect(_bubble, findsNothing);
    expect(_badge, findsOneWidget);
    expect(host.closed, isEmpty);
  });

  testWidgets('a tap opens the chat, and one that arrives while it is open is never shown', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.preview = 'Hello');
    await tester.tap(find.text('Hello'));
    await tester.pump();
    await tester.pump();
    expect(host.open, isTrue);
    expect(_bubble, findsNothing);
    expect(host.closed, [UiChatPreviewCloseReason.opened]);
    await host.change(tester, () => host.preview = 'Again');
    expect(_bubble, findsNothing);
    await host.change(tester, () => host.open = false);
    expect(_bubble, findsNothing);
    expect(host.closed, hasLength(1));
  });

  testWidgets('its close button and Escape dismiss it to the badge, focus going to the launcher', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.preview = 'One');
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_bubble, findsNothing);
    expect(_badge, findsOneWidget);

    await host.change(tester, () => host.preview = 'Two');
    Focus.of(tester.element(find.descendant(of: _close, matching: find.byType(UiIcon)))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(_bubble, findsNothing);
    expect(host.open, isFalse);
    expect(host.closed, [UiChatPreviewCloseReason.dismissed, UiChatPreviewCloseReason.dismissed]);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'chat launcher');
  });

  testWidgets('hover and focus stop the clock; let go, it stays at least a second', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.preview = 'Hello');
    await _pass(tester, 5400);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(_box(tester).center);
    await _pass(tester, 9000);
    expect(host.closed, isEmpty);
    Focus.of(tester.element(find.text('Hello'))).requestFocus();
    await tester.pump();
    await mouse.moveTo(Offset.zero);
    await _pass(tester, 9000);
    expect(host.closed, isEmpty);
    FocusManager.instance.primaryFocus!.unfocus();
    await _pass(tester, 800);
    expect(host.closed, isEmpty);
    await _pass(tester, 300);
    expect(host.closed, [UiChatPreviewCloseReason.timeout]);
  });

  testWidgets('one live, named button; silent once it leaves', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.preview = _long);
    final node = tester.getSemantics(find.text(_long));
    expect(node, isSemantics(label: 'Open chat: $_long', isButton: true, isLiveRegion: true, hasTapAction: true));
    expect(find.semantics.byLabel(RegExp('Your building')), findsOneWidget);
    expect(tester.getSemantics(_close), isSemantics(label: 'Dismiss the message', isButton: true, isLiveRegion: false));
    await _pass(tester, 5700);
    expect(find.semantics.byLabel(RegExp('Your building')), findsNothing);
    semantics.dispose();
  });

  testWidgets('wins over the teaser', (tester) async {
    final host = _Host()..teaser = 'Ask me';
    await host.pump(tester);
    expect(find.text('Ask me'), findsOneWidget);
    await host.change(tester, () => host.preview = 'Hello');
    expect(find.text('Ask me'), findsNothing);
    await _pass(tester, 6400);
    expect(find.text('Ask me'), findsOneWidget);
  });

  for (final width in [900.0, 390.0, 320.0]) {
    for (final launcher in UiChatLauncher.values) {
      for (final position in UiChatPosition.values) {
        for (final dir in TextDirection.values) {
          testWidgets('beside the launcher, on screen, at most 260 by three lines ($width ${launcher.name} ${position.name} ${dir.name})', (tester) async {
            final window = Size(width, 700);
            final host = _Host()
              ..launcher = launcher
              ..position = position;
            await host.pump(tester, window: window, dir: dir);
            final before = _launcher(tester);
            for (final text in ['Hi', _long, 'https://example.com/${'averylongword' * 20}']) {
              await host.change(tester, () => host.preview = text);
              final l = _launcher(tester), b = _box(tester);
              expect(l, before, reason: 'the launcher does not move');
              final left = l.center.dx < width / 2;
              expect(left, (position == UiChatPosition.start) == (dir == TextDirection.ltr));
              expect(left ? b.left - l.right : l.left - b.right, moreOrLessEquals(12));
              expect(b.width, lessThanOrEqualTo(260));
              expect(Offset.zero & window, predicate<Rect>((r) => r.contains(b.topLeft) && r.contains(b.bottomRight)));
              if (b.height <= l.height) {
                expect(b.center.dy, moreOrLessEquals(l.center.dy));
              } else {
                expect(b.bottom, moreOrLessEquals(l.bottom));
              }
              final p = tester.renderObject<RenderParagraph>(find.descendant(of: _bubble, matching: find.byType(RichText)).first);
              expect(p.size.height, lessThan(4 * 13 * 1.45));
              expect(p.didExceedMaxLines, text != 'Hi');
            }
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }

  testWidgets('draggable: hidden and held during a drag, then on the other side, inside the insets', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = _Host()
      ..launcher = UiChatLauncher.draggable
      ..insets = const UiChatInsets(top: 30, bottom: 100, side: 20);
    await host.pump(tester);
    await host.change(tester, () => host.preview = _long);
    expect(_box(tester).bottom, 600);
    final opacity = find.ancestor(of: _bubble, matching: find.byType(Opacity)).first;
    expect(tester.widget<Opacity>(opacity).opacity, 1);

    final drag = await tester.startGesture(_launcher(tester).center);
    await drag.moveBy(const Offset(-30, -30));
    await drag.moveBy(const Offset(-700, -520));
    await tester.pump();
    expect(tester.widget<Opacity>(opacity).opacity, 0);
    // Still the same node for a screen reader, so it isn't read out again.
    expect(find.semantics.byLabel(RegExp('Your building')), findsOneWidget);
    await _pass(tester, 9000);
    expect(host.closed, isEmpty);
    await drag.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    final l = _launcher(tester), b = _box(tester);
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    expect(l.left, 20);
    expect(b.left, l.right + 12);
    expect(b.top, l.top, reason: 'in the upper half it hangs down');
    await _pass(tester, 6500);
    expect(host.closed, [UiChatPreviewCloseReason.timeout]);
    semantics.dispose();
  });

  testWidgets('draggable: dropped on the X, the preview goes with the bubble', (tester) async {
    final host = _Host()..launcher = UiChatLauncher.draggable;
    await host.pump(tester);
    await host.change(tester, () => host.preview = 'Hello');
    final from = _launcher(tester).center;
    await tester.timedDragFrom(from, const Offset(450, 700 - 56) - from, const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(_bubble, findsNothing);
    expect(host.closed, [UiChatPreviewCloseReason.dismissed]);
    await host.change(tester, () => host.preview = 'Again');
    expect(_bubble, findsNothing);
  });

  testWidgets('springs out of the launcher; with reduced motion it is just there, then gone', (tester) async {
    final host = _Host();
    await host.pump(tester);
    host._set(() => host.preview = 'Hello');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));
    final small = _box(tester).width;
    await tester.pump(const Duration(milliseconds: 500));
    expect(small, lessThan(_box(tester).width * 0.98));

    final still = _Host();
    await tester.pumpWidget(const SizedBox());
    await still.pump(tester, still: true);
    still._set(() => still.preview = 'Hello');
    await tester.pump();
    final full = _box(tester);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.pump(const Duration(milliseconds: 500));
    expect(_box(tester), full);
    await tester.tap(_close);
    await tester.pump();
    await tester.pump();
    expect(_bubble, findsNothing);
    expect(_badge, findsOneWidget);
  });
}

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

/// The widget on a page pushed over a home page, so that back has somewhere to go.
class _Host {
  bool open = false;
  bool closeOnBack = true;
  bool wired = true;
  int lines = 1;
  Widget? avatar;
  final changes = <bool>[];
  late StateSetter _set;
  late BuildContext page;

  Future<void> pump(WidgetTester tester, {Size window = const Size(900, 700), bool push = true}) async {
    tester.view.physicalSize = window * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    Widget chat() => StatefulBuilder(builder: (context, set) {
          _set = set;
          page = context;
          return Stack(children: [
            const Positioned(left: 0, top: 0, child: Text('the page')),
            UiChatWidget(
              open: open,
              closeOnBack: closeOnBack,
              avatar: avatar,
              onOpenChanged: wired
                  ? (v) {
                      changes.add(v);
                      set(() => open = v);
                    }
                  : null,
              footer: const UiChatComposer(),
              child: Column(children: [for (var i = 0; i < lines; i++) SizedBox(height: 40, child: Text('line $i'))]),
            ),
          ]);
        });
    await tester.pumpWidget(UiApp(theme: UiThemeName.dark, home: push ? const Text('home') : chat()));
    if (push) {
      Navigator.of(tester.element(find.text('home'))).push(UiPageRoute<void>(builder: (_) => chat()));
      await tester.pumpAndSettle();
    }
  }

  Future<void> change(WidgetTester tester, VoidCallback f) async {
    _set(f);
    await tester.pumpAndSettle();
  }
}

Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

Future<void> _backGesture(WidgetTester tester) async {
  Future<void> send(String method, [Object? arguments]) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/backgesture',
        const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
        (_) {},
      );
  await send('startBackGesture', <String, Object?>{'touchOffset': <double>[5, 300], 'progress': 0.0, 'swipeEdge': 0});
  await send('updateBackGestureProgress', <String, Object?>{'touchOffset': <double>[200, 300], 'progress': 0.6, 'swipeEdge': 0});
  await tester.pump();
  await send('commitBackGesture');
  await tester.pumpAndSettle();
}

ScrollPosition _log(WidgetTester tester) =>
    tester.state<ScrollableState>(find.ancestor(of: find.text('line 0'), matching: find.byType(Scrollable)).first).position;

void main() {
  final avatar = find.byKey(const ValueKey('ui-chat-avatar'));
  final panel = find.text('line 0');

  for (final window in const [Size(900, 700), Size(390, 700)]) {
    final at = window.width.round();

    testWidgets('tapping the avatar closes the panel, like the arrow ($at)', (tester) async {
      final host = _Host()..open = true;
      await host.pump(tester, window: window);
      expect(tester.getSize(avatar), const Size(44, 44));
      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(host.changes, [false]);
      expect(panel, findsNothing);
    });

    testWidgets('closeOnBack: back closes the open panel, then leaves the page ($at)', (tester) async {
      final host = _Host()..open = true;
      await host.pump(tester, window: window);
      await _back(tester);
      expect(host.changes, [false]);
      expect(panel, findsNothing);
      expect(find.text('the page'), findsOneWidget);
      await _back(tester);
      expect(host.changes, [false]);
      expect(find.text('the page'), findsNothing);
      expect(find.text('home'), findsOneWidget);
    });
  }

  testWidgets('the avatar is not a button to screen readers or the keyboard', (tester) async {
    final semantics = tester.ensureSemantics();
    final host = _Host()
      ..open = true
      ..avatar = const Text('AV');
    await host.pump(tester);
    expect(find.text('AV'), findsOneWidget);
    expect(find.semantics.byLabel('AV'), findsNothing);
    expect(find.semantics.byLabel('Close the assistant'), findsOne);
    expect(find.semantics.byAction(SemanticsAction.tap).evaluate().where((n) => n.rect.size == const Size(44, 44) && n.label.isEmpty), isEmpty);
    expect(find.descendant(of: avatar, matching: find.byType(Focus)), findsNothing);
    semantics.dispose();
  });

  testWidgets('closeOnBack off (the default): back leaves the page with the panel open', (tester) async {
    expect(const UiChatWidget(child: SizedBox()).closeOnBack, isFalse);
    final host = _Host()
      ..open = true
      ..closeOnBack = false;
    await host.pump(tester);
    await _back(tester);
    expect(host.changes, isEmpty);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('the page'), findsNothing);
  });

  testWidgets('closeOnBack: a closed panel leaves back alone, also after being open', (tester) async {
    final host = _Host();
    await host.pump(tester);
    await host.change(tester, () => host.open = true);
    await host.change(tester, () => host.open = false);
    await _back(tester);
    expect(host.changes, isEmpty);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('the page'), findsNothing);
  });

  testWidgets('closeOnBack without onOpenChanged does not trap back', (tester) async {
    final host = _Host()
      ..open = true
      ..wired = false;
    await host.pump(tester);
    await _back(tester);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('the page'), findsNothing);
  });

  testWidgets('closeOnBack: a predictive back gesture closes the panel, the next one leaves', (tester) async {
    final host = _Host()..open = true;
    await host.pump(tester);
    await _backGesture(tester);
    expect(host.changes, [false]);
    expect(find.text('the page'), findsOneWidget);
    await _backGesture(tester);
    expect(find.text('home'), findsOneWidget);
    expect(find.text('the page'), findsNothing);
  });

  testWidgets('closeOnBack: the system is told the app takes back only while the panel is open', (tester) async {
    final handles = <bool>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.setFrameworkHandlesBack') handles.add(call.arguments as bool);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final host = _Host();
    await host.pump(tester, push: false);
    await host.change(tester, () => host.open = true);
    expect(handles.last, isTrue);
    await host.change(tester, () => host.open = false);
    expect(handles.last, isFalse);
  });

  testWidgets('closeOnBack: a dialog or a page above the chat takes back first', (tester) async {
    final host = _Host()..open = true;
    await host.pump(tester);
    showUiConfirm(context: host.page, title: 'Sure?');
    await tester.pumpAndSettle();
    await _back(tester);
    expect(find.text('Sure?'), findsNothing);
    expect(host.changes, isEmpty);
    expect(panel, findsOneWidget);

    Navigator.of(host.page).push(UiPageRoute<void>(builder: (_) => const Text('above')));
    await tester.pumpAndSettle();
    await _back(tester);
    expect(find.text('above'), findsNothing);
    expect(host.changes, isEmpty);
    expect(panel, findsOneWidget);

    await _back(tester);
    expect(host.changes, [false]);
  });

  testWidgets('closeOnBack can be switched without losing what was typed', (tester) async {
    final host = _Host()
      ..open = true
      ..closeOnBack = false;
    await host.pump(tester);
    await tester.enterText(find.byType(EditableText), 'half a question');
    await host.change(tester, () => host.closeOnBack = true);
    expect(find.text('half a question'), findsOneWidget);
  });

  for (final window in const [Size(900, 700), Size(390, 700)]) {
    testWidgets('a new message scrolls to the end only when the newest was showing (${window.width.round()})', (tester) async {
      final host = _Host()
        ..open = true
        ..lines = 40;
      await host.pump(tester, window: window);
      final log = _log(tester);
      expect(log.pixels, log.maxScrollExtent);
      double fromEnd() => log.maxScrollExtent - log.pixels;

      var before = log.maxScrollExtent;
      await host.change(tester, () => host.lines++);
      expect(log.maxScrollExtent, greaterThan(before));
      expect(fromEnd(), 0);

      log.jumpTo(log.maxScrollExtent - 48);
      await host.change(tester, () => host.lines++);
      expect(fromEnd(), 0);

      log.jumpTo(log.maxScrollExtent - 49);
      var at = log.pixels;
      before = log.maxScrollExtent;
      await host.change(tester, () => host.lines++);
      expect(log.maxScrollExtent, greaterThan(before));
      expect(log.pixels, at);

      log.jumpTo(100);
      await host.change(tester, () => host.lines += 3);
      expect(log.pixels, 100);

      // Back at the end it follows again, one message after another.
      log.jumpTo(log.maxScrollExtent);
      for (var i = 0; i < 3; i++) {
        await host.change(tester, () => host.lines++);
        expect(fromEnd(), 0);
      }
      at = log.maxScrollExtent - 200;
      log.jumpTo(at);
      await host.change(tester, () => host.lines++);
      expect(log.pixels, at);
    });
  }

  testWidgets('a log that first outgrows its panel with a new message goes to the end', (tester) async {
    final host = _Host()..open = true;
    await host.pump(tester);
    final log = _log(tester);
    expect(log.maxScrollExtent, 0);
    await host.change(tester, () => host.lines = 40);
    expect(log.maxScrollExtent, greaterThan(0));
    expect(log.pixels, log.maxScrollExtent);
  });
}

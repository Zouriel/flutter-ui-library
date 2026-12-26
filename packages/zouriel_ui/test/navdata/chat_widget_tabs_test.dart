import 'dart:ui' show GestureSettings;

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// The chat with a Pictures tab, as an app would hold it.
class _App extends StatefulWidget {
  const _App({super.key, this.pictures = true, this.tab = 'chat', this.ownTab = false, this.launcher = UiChatLauncher.floating});
  final UiChatLauncher launcher;
  final bool pictures;
  final String tab;

  /// The widget keeps the open tab itself.
  final bool ownTab;

  @override
  State<_App> createState() => _AppState();
}

class _AppState extends State<_App> {
  bool open = true;
  late String tab = widget.tab;
  late bool pictures = widget.pictures;
  bool notes = false;
  bool busy = false;
  String? badge = '2';
  String? preview;
  int messages = 40;
  int photos = 40;
  final List<String> heard = [];
  final message = TextEditingController();
  final words = TextEditingController();
  final messageFocus = FocusNode();
  final wordsFocus = FocusNode();

  void change(VoidCallback fn) => setState(fn);

  @override
  void dispose() {
    message.dispose();
    words.dispose();
    messageFocus.dispose();
    wordsFocus.dispose();
    super.dispose();
  }

  Widget _field(String key, TextEditingController controller, FocusNode node) => EditableText(
        key: ValueKey(key),
        controller: controller,
        focusNode: node,
        style: const TextStyle(fontSize: 14),
        cursorColor: context.ui.primary,
        backgroundCursorColor: context.ui.surface,
      );

  @override
  Widget build(BuildContext context) => Stack(children: [
        UiChatWidget(
          open: open,
          onOpenChanged: (v) => setState(() => open = v),
          title: 'Helper',
          launcher: widget.launcher,
          chatLabel: 'Talk',
          tab: widget.ownTab ? null : tab,
          onTabChanged: (v) => setState(() {
            heard.add(v);
            tab = v;
          }),
          preview: preview,
          footer: _field('message', message, messageFocus),
          panels: [
            if (pictures)
              UiChatPanel(
                value: 'pictures',
                label: 'Pictures',
                badge: badge,
                badgeLabel: badge == null ? null : '2 new',
                busy: busy,
                footer: _field('words', words, wordsFocus),
                child: Column(children: [for (var i = 0; i < photos; i++) SizedBox(height: 30, child: Text('photo $i'))]),
              ),
            if (notes) const UiChatPanel(value: 'notes', label: 'Notes', child: Text('A note')),
          ],
          child: Column(children: [for (var i = 0; i < messages; i++) SizedBox(height: 30, child: Text('line $i'))]),
        ),
      ]);
}

ScrollPosition _scrollOf(WidgetTester tester, String text) => tester
    .state<ScrollableState>(find.ancestor(of: find.text(text, skipOffstage: false), matching: find.byType(Scrollable, skipOffstage: false)).first)
    .position;

void main() {
  final strip = find.byKey(const ValueKey('ui-chat-strip'));
  Finder tab(String label) => find.descendant(of: strip, matching: find.text(label));
  final key = GlobalKey<_AppState>();
  _AppState app() => key.currentState!;

  Future<void> pump(WidgetTester tester, {Size size = const Size(390, 700), bool pictures = true, String tab = 'chat', bool ownTab = false, UiChatLauncher launcher = UiChatLauncher.floating}) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    await pumpUi(tester, size: size, SizedBox.fromSize(size: size, child: _App(key: key, pictures: pictures, tab: tab, ownTab: ownTab, launcher: launcher)));
  }

  Future<void> change(WidgetTester tester, void Function(_AppState a) fn) async {
    app().change(() => fn(app()));
    await tester.pumpAndSettle();
  }

  testWidgets('no strip without panels', (tester) async {
    await pump(tester, pictures: false);
    expect(strip, findsNothing);
    expect(find.byType(UiTabs), findsNothing);
    expect(find.text('line 39'), findsOneWidget);
  });

  for (final size in const [Size(360, 700), Size(390, 700), Size(1440, 900)]) {
    testWidgets('equal tabs under the header, at least 44 high (${size.width.round()})', (tester) async {
      await pump(tester, size: size);
      final cells = find.descendant(of: strip, matching: find.byType(UiInteractive));
      expect(cells, findsNWidgets(2));
      final a = tester.getSize(cells.first);
      final b = tester.getSize(cells.last);
      expect(a.width, moreOrLessEquals(b.width, epsilon: 0.1));
      expect(a.height, greaterThanOrEqualTo(44));
      expect(tester.getTopLeft(strip).dy, greaterThanOrEqualTo(tester.getBottomLeft(find.text('Helper')).dy));

      final panel = tester.getRect(find.byKey(const ValueKey('ui-chat-body')));
      await tester.tap(tab('Pictures'));
      await tester.pumpAndSettle();
      expect(app().tab, 'pictures');
      expect(app().open, isTrue);
      expect(tester.getRect(find.byKey(const ValueKey('ui-chat-body'))), panel);
      expect(find.text('photo 0').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each tab keeps its scroll place and what was typed; a panel opens at its top and never jumps', (tester) async {
    await pump(tester);
    expect(find.text('photo 0', skipOffstage: false), findsNothing);
    _scrollOf(tester, 'line 0').jumpTo(120);
    app().message.text = 'half a sentence';
    await tester.tap(tab('Pictures'));
    await tester.pumpAndSettle();
    final photos = _scrollOf(tester, 'photo 0');
    expect(photos.pixels, 0);
    await change(tester, (a) => a.photos = 60);
    expect(photos.pixels, 0);
    photos.jumpTo(200);
    await change(tester, (a) => a.photos = 80);
    expect(photos.pixels, 200);
    final state = tester.state(find.byKey(const ValueKey('words')));

    await tester.tap(tab('Talk'));
    await tester.pumpAndSettle();
    expect(_scrollOf(tester, 'line 0').pixels, 120);
    expect(app().message.text, 'half a sentence');
    await tester.tap(tab('Pictures'));
    await tester.pumpAndSettle();
    expect(_scrollOf(tester, 'photo 0').pixels, 200);
    expect(tester.state(find.byKey(const ValueKey('words'))), same(state));
  });

  testWidgets('a message that arrives behind another tab is there on return, if the newest was showing', (tester) async {
    await pump(tester);
    await change(tester, (a) => a.tab = 'pictures');
    await change(tester, (a) => a.messages = 60);
    await change(tester, (a) => a.tab = 'chat');
    final log = _scrollOf(tester, 'line 0');
    expect(log.pixels, log.maxScrollExtent);
    log.jumpTo(100);
    await change(tester, (a) => a.tab = 'pictures');
    await change(tester, (a) => a.messages = 80);
    await change(tester, (a) => a.tab = 'chat');
    expect(log.pixels, 100);
  });

  testWidgets('arrows, Home and End move along the strip', (tester) async {
    await pump(tester);
    await change(tester, (a) => a.notes = true);
    for (var i = 0; i < 12 && !(FocusManager.instance.primaryFocus!.debugLabel ?? '').startsWith('tab '); i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
    }
    for (final (k, value) in [
      (LogicalKeyboardKey.arrowRight, 'pictures'),
      (LogicalKeyboardKey.end, 'notes'),
      (LogicalKeyboardKey.arrowRight, 'chat'),
      (LogicalKeyboardKey.arrowLeft, 'notes'),
      (LogicalKeyboardKey.home, 'chat'),
    ]) {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
      expect(app().tab, value);
      expect(FocusManager.instance.primaryFocus!.debugLabel, startsWith('tab '));
    }
  });

  testWidgets('the badge and the working ring are spoken, the hidden tab is not', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.semantics.byLabel(RegExp('Pictures[\\s\\S]*2 new')), findsOne);
    expect(find.byKey(const ValueKey('ui-tab-busy')), findsNothing);
    app().change(() => app()
      ..busy = true
      ..badge = null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byKey(const ValueKey('ui-tab-busy')), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('Pictures[\\s\\S]*Working')), findsOne);
    app().change(() => app()
      ..busy = false
      ..tab = 'pictures');
    await tester.pumpAndSettle();
    expect(find.semantics.byPredicate((n) => n.role == SemanticsRole.tabPanel && n.label == 'Pictures'), findsOne);
    expect(find.semantics.byPredicate((n) => n.role == SemanticsRole.tabPanel && n.label == 'Talk'), findsNothing);
    expect(find.semantics.byLabel('line 39'), findsNothing);
    handle.dispose();
  });

  for (final ownTab in [false, true]) {
    testWidgets('back to the chat when the open panel goes (${ownTab ? 'its own tab' : 'the app\'s tab'})', (tester) async {
      await pump(tester, ownTab: ownTab);
      await change(tester, (a) => a.notes = true);
      await tester.tap(tab('Pictures'));
      await tester.pumpAndSettle();
      await change(tester, (a) => a.notes = false);
      expect(app().heard, ['pictures']);
      app().wordsFocus.requestFocus();
      await tester.pumpAndSettle();
      await change(tester, (a) => a.pictures = false);
      expect(app().heard, ['pictures', 'chat']);
      expect(strip, findsNothing);
      expect(find.text('line 39').hitTestable(), findsOneWidget);
      // Still in the chat: Escape closes it.
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(app().open, isFalse);
      await change(tester, (a) => a
        ..open = true
        ..pictures = true);
      expect(find.text('line 39').hitTestable(), findsOneWidget);
    });
  }

  testWidgets('a tab asked for before its panel is there opens when it comes', (tester) async {
    await pump(tester, pictures: false, tab: 'pictures');
    expect(find.text('line 39').hitTestable(), findsOneWidget);
    await change(tester, (a) => a.pictures = true);
    expect(find.text('photo 0').hitTestable(), findsOneWidget);
    expect(app().heard, isEmpty);
  });

  testWidgets('the app switching tabs keeps the focus place; a press on the strip closes the keyboard', (tester) async {
    await pump(tester);
    app().messageFocus.requestFocus();
    await tester.pump();
    await change(tester, (a) => a.tab = 'pictures');
    expect(app().messageFocus.hasFocus, isFalse);
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'chat panel');
    app().wordsFocus.requestFocus();
    await tester.pump();
    await change(tester, (a) => a.tab = 'chat');
    expect(app().messageFocus.hasPrimaryFocus, isTrue);
    await change(tester, (a) => a.tab = 'pictures');
    expect(app().wordsFocus.hasPrimaryFocus, isTrue);
    await tester.tap(tab('Talk'));
    await tester.pumpAndSettle();
    expect(app().wordsFocus.hasFocus, isFalse);
    expect(app().messageFocus.hasFocus, isFalse);
  });

  testWidgets('the launcher opens the last tab, the preview the chat', (tester) async {
    await pump(tester, size: const Size(900, 700));
    await tester.tap(tab('Pictures'));
    await tester.pumpAndSettle();
    await change(tester, (a) => a.open = false);
    await tester.tap(find.bySemanticsLabel('Open the assistant'));
    await tester.pumpAndSettle();
    expect(find.text('photo 0').hitTestable(), findsOneWidget);
    await change(tester, (a) => a.open = false);
    app().change(() => app().preview = 'Your page is ready');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.text('Your page is ready'));
    await tester.pumpAndSettle();
    expect(app().open, isTrue);
    expect(app().tab, 'chat');
    expect(find.text('line 39').hitTestable(), findsOneWidget);
  });

  for (final (width, launcher) in [(360.0, UiChatLauncher.floating), (390.0, UiChatLauncher.floating), (390.0, UiChatLauncher.draggable)]) {
    testWidgets('the footer stays above the phone keyboard and the body scrolls ($width, ${launcher.name})', (tester) async {
      await pump(tester, size: Size(width, 700), tab: 'pictures', launcher: launcher);
      final dpr = tester.view.devicePixelRatio;
      tester.view.gestureSettings = GestureSettings(physicalTouchSlop: 8 * dpr);
      final field = find.byKey(const ValueKey('words'));
      final low = tester.getBottomLeft(field).dy;
      tester.view.viewInsets = FakeViewPadding(bottom: 300 * dpr);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(field).dy, moreOrLessEquals(low - 300, epsilon: 0.1));
      expect(tester.getTopLeft(find.text('Helper')).dy, greaterThanOrEqualTo(0));
      final photos = _scrollOf(tester, 'photo 0');
      await tester.drag(find.text('photo 3'), const Offset(0, -120));
      await tester.pumpAndSettle();
      expect(photos.pixels, greaterThan(50));
      photos.jumpTo(photos.maxScrollExtent);
      await tester.pump();
      expect(tester.getBottomLeft(find.text('photo 39')).dy, lessThan(400));
      expect(find.text('photo 39').hitTestable(), findsOneWidget);
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(field).dy, low);
    });
  }

  testWidgets('a page that already made room for the keyboard is not shortened twice', (tester) async {
    tester.view.physicalSize = const Size(390, 700) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UiApp(
      home: Builder(
        builder: (context) => Padding(padding: MediaQuery.viewInsetsOf(context), child: _App(key: key, tab: 'pictures')),
      ),
    ));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('words'));
    final low = tester.getBottomLeft(field).dy;
    tester.view.viewInsets = FakeViewPadding(bottom: 300 * tester.view.devicePixelRatio);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(field).dy, moreOrLessEquals(low - 300, epsilon: 0.1));
  });
}

import 'dart:ui' show GestureSettings, SemanticsRole, Tristate;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

// 0.142.0: an item with actions grows a blob up out of its button, and the floating bar.

const _actions = [
  UiBottomNavAction(label: 'Event', value: 'event', icon: HugeIcons.strokeRoundedCalendar03, description: 'Invitations, replies and an album'),
  UiBottomNavAction(label: 'Album for a client', value: 'album', icon: HugeIcons.strokeRoundedAlbum02),
];

List<UiBottomNavItem> _items({int at = 2, List<UiBottomNavAction> actions = _actions}) => [
      const UiBottomNavItem(label: 'Feed', value: 'feed', icon: HugeIcons.strokeRoundedNews),
      const UiBottomNavItem(label: 'Inbox', value: 'inbox', icon: HugeIcons.strokeRoundedInbox, badge: '3'),
      const UiBottomNavItem(label: 'Templates', value: 'templates', icon: HugeIcons.strokeRoundedAlbum02),
      const UiBottomNavItem(label: 'Me', value: 'me', icon: HugeIcons.strokeRoundedUserCircle),
    ]..insert(at, UiBottomNavItem(label: 'New', value: 'new', icon: HugeIcons.strokeRoundedPlusSign, actions: actions));

class _Shell extends StatefulWidget {
  const _Shell({this.floating = true, this.at = 2, this.onPageTap, this.onPageBack});
  final bool floating;
  final int at;
  final VoidCallback? onPageTap;
  final VoidCallback? onPageBack;

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  String active = 'feed';
  final List<UiBottomNavActionEvent> chosen = [];
  late List<UiBottomNavItem> items = _items(at: widget.at);
  final ScrollController scroll = ScrollController();

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        // An app shell that would go to its first tab on Back.
        canPop: widget.onPageBack == null,
        onPopInvokedWithResult: (didPop, _) => didPop ? null : widget.onPageBack!(),
        child: Stack(children: [
          Positioned.fill(
            child: ListView.builder(
              controller: scroll,
              itemCount: 60,
              itemBuilder: (context, i) => GestureDetector(behavior: HitTestBehavior.opaque, onTap: widget.onPageTap, child: SizedBox(height: 48, child: Text('Row $i'))),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: UiBottomNav(items: items, active: active, label: 'Main', floating: widget.floating, onChanged: (v) => setState(() => active = v), onAction: chosen.add),
          ),
        ]),
      );
}

Future<_ShellState> _pump(WidgetTester tester, _Shell shell, {Size size = const Size(390, 844), TextDirection dir = TextDirection.ltr, UiThemeName theme = UiThemeName.light, double text = 1, bool still = false, EdgeInsets safe = EdgeInsets.zero}) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  // As a phone reports it: scroll views take a finger after 8, not the test default of 18.
  tester.view.gestureSettings = GestureSettings(physicalTouchSlop: 8 * tester.view.devicePixelRatio);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UiApp(
    theme: theme,
    textDirection: dir,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(text), disableAnimations: still, padding: safe),
      child: child!,
    ),
    home: shell,
  ));
  await tester.pumpAndSettle();
  return tester.state(find.byType(_Shell));
}

/// The button on the page; its picture in the overlay has the same words.
Finder get _new => find.bySemanticsLabel('New').first;
Finder _tile(String label) => find.descendant(of: find.byType(UiBottomNav), matching: find.text(label)).first;
Finder get _menu => find.byWidgetPredicate((w) => w is Semantics && w.properties.role == SemanticsRole.menu);
Finder _row(String label) => find.ancestor(of: find.text(label), matching: find.byType(UiInteractive)).first;
Rect _bar(WidgetTester tester) => tester.getRect(find.descendant(of: find.byType(UiBottomNav), matching: find.byType(KeyedSubtree)).first);
Future<void> _back(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('opens on a tap without navigating, one shape with the bar, first choice focused', (tester) async {
    final s = await _pump(tester, const _Shell());
    expect(_menu, findsNothing);
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    expect(s.active, 'feed');
    expect(s.chosen, isEmpty);
    final menu = tester.getRect(_menu), bar = _bar(tester);
    expect(bar.top - menu.bottom, closeTo(18, 0.01));
    expect(menu.center.dx, closeTo(bar.center.dx, 0.01));
    for (final a in ['Event', 'Album for a client']) {
      expect(tester.getSize(_row(a)).height, greaterThanOrEqualTo(48));
    }
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'UiBottomNavAction 0');
  });

  testWidgets('grows out of the button: half way it is smaller than the end, clipped choices not yet solid', (tester) async {
    await _pump(tester, const _Shell());
    await tester.tap(_tile('New'));
    await tester.pump();
    final heights = <double>[];
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      final clip = tester.widgetList<ClipRRect>(find.ancestor(of: _menu, matching: find.byType(ClipRRect))).first;
      heights.add(clip.clipper!.getClip(tester.getSize(_menu)).height);
    }
    final end = tester.getSize(_menu).height;
    final half = heights.indexWhere((h) => h > end * 0.35 && h < end * 0.75);
    expect(half, greaterThan(0));
    // Springs past the end a little, then rests on it.
    expect(heights.reduce((a, b) => a > b ? a : b), greaterThan(end));
    await tester.pumpAndSettle();
    final clip = tester.widgetList<ClipRRect>(find.ancestor(of: _menu, matching: find.byType(ClipRRect))).first;
    expect(clip.clipper!.getClip(tester.getSize(_menu)).height, closeTo(end, 0.5));
  });

  testWidgets('a choice is reported, closes the blob and gives focus back', (tester) async {
    final s = await _pump(tester, const _Shell());
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Album for a client'));
    expect(s.chosen, const [UiBottomNavActionEvent(item: 'new', action: 'album')]);
    // Its closing picture takes no second tap.
    await tester.pump(const Duration(milliseconds: 30));
    await tester.tap(find.text('Event'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(s.chosen, hasLength(1));
    expect(_menu, findsNothing);
    expect(s.active, 'feed');
    expect(FocusManager.instance.primaryFocus!.debugLabel, 'UiBottomNav new');
  });

  testWidgets('a second press closes it, and pressed again half way it opens again', (tester) async {
    await _pump(tester, const _Shell());
    await tester.tap(_tile('New'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 120));
    await tester.tapAt(tester.getCenter(_new));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 40));
    expect(_menu, findsOneWidget);
    await tester.tapAt(tester.getCenter(_new));
    await tester.pumpAndSettle();
    expect(_menu, findsOneWidget);
    await tester.tapAt(tester.getCenter(_new));
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
  });

  testWidgets('closes quicker than it opens', (tester) async {
    await _pump(tester, const _Shell());
    await tester.tap(_tile('New'));
    final open = await tester.pumpAndSettle(const Duration(milliseconds: 10));
    await tester.tapAt(tester.getCenter(_new));
    final close = await tester.pumpAndSettle(const Duration(milliseconds: 10));
    expect(close, lessThan(open));
  });

  testWidgets('a tap outside closes it and does nothing else; the page still scrolls', (tester) async {
    var taps = 0;
    final s = await _pump(tester, _Shell(onPageTap: () => taps++));
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(100, 100));
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    expect(taps, 0);
    await tester.tapAt(const Offset(100, 100));
    expect(taps, 1);
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(100, 300), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(s.scroll.offset, greaterThan(100));
    expect(_menu, findsNothing);
  });

  testWidgets('Back closes it and nothing else on the page hears of it', (tester) async {
    var backs = 0;
    final s = await _pump(tester, _Shell(onPageBack: () => backs++));
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await _back(tester);
    expect(_menu, findsNothing);
    expect(backs, 0);
    expect(s.mounted, isTrue);
    await _back(tester);
    expect(backs, 1);
  });

  testWidgets('closed any other way, it leaves no extra Back behind', (tester) async {
    var backs = 0;
    await _pump(tester, _Shell(onPageBack: () => backs++));
    for (final close in <Future<void> Function()>[
      () => tester.tapAt(tester.getCenter(_new)),
      () => tester.tapAt(const Offset(100, 100)),
      () => tester.tap(find.text('Event')),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    ]) {
      await tester.tapAt(tester.getCenter(_new));
      await tester.pumpAndSettle();
      expect(_menu, findsOneWidget);
      await close();
      await tester.pumpAndSettle();
      expect(_menu, findsNothing);
      final before = backs;
      await _back(tester);
      expect(backs, before + 1);
    }
  });

  testWidgets('a page pushed by the choice stays, and Back returns from it', (tester) async {
    late BuildContext page;
    tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UiApp(
      home: Builder(builder: (context) {
        page = context;
        return Align(
          alignment: Alignment.bottomCenter,
          child: UiBottomNav(items: _items(), floating: true, onAction: (e) => Navigator.of(page).push(UiPageRoute<void>(builder: (_) => Text('Making ${e.action}')))),
        );
      }),
    ));
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Event'));
    await tester.pumpAndSettle();
    expect(find.text('Making event'), findsOneWidget);
    await _back(tester);
    expect(find.text('Making event'), findsNothing);
    expect(find.byType(UiBottomNav), findsOneWidget);
    expect(_menu, findsNothing);
  });

  testWidgets('keyboard: Enter opens, arrows, Home, End, Escape and Tab', (tester) async {
    await _pump(tester, const _Shell());
    String? at() => FocusManager.instance.primaryFocus?.debugLabel;
    Future<void> key(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }

    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await key(LogicalKeyboardKey.escape);
    expect(at(), 'UiBottomNav new');
    await key(LogicalKeyboardKey.enter);
    expect(at(), 'UiBottomNavAction 0');
    await key(LogicalKeyboardKey.arrowDown);
    expect(at(), 'UiBottomNavAction 1');
    await key(LogicalKeyboardKey.arrowDown);
    expect(at(), 'UiBottomNavAction 0');
    await key(LogicalKeyboardKey.arrowUp);
    expect(at(), 'UiBottomNavAction 1');
    await key(LogicalKeyboardKey.home);
    expect(at(), 'UiBottomNavAction 0');
    await key(LogicalKeyboardKey.end);
    expect(at(), 'UiBottomNavAction 1');
    await key(LogicalKeyboardKey.tab);
    expect(_menu, findsNothing);
    expect(at(), isNot(startsWith('UiBottomNavAction')));
    expect(at(), isNot('UiBottomNav new'));
  });

  testWidgets('semantics: a button that expands, a named menu of items, said once', (tester) async {
    final handle = tester.ensureSemantics();
    await _pump(tester, const _Shell());
    expect(tester.getSemantics(_new).getSemanticsData().flagsCollection.isExpanded, Tristate.isFalse);
    expect(tester.getSemantics(find.bySemanticsLabel('Feed')).getSemanticsData().flagsCollection.isExpanded, Tristate.none);
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(_menu).getSemanticsData().label, 'New');
    expect(find.bySemanticsLabel('Event, Invitations, replies and an album'), findsOneWidget);
    // The bar stays readable under its picture, and the picture says nothing.
    expect(find.bySemanticsLabel('Feed'), findsOneWidget);
    expect(find.bySemanticsLabel('Inbox, 3'), findsOneWidget);
    final button = find.bySemanticsLabel('New').evaluate().map((e) => tester.getSemantics(find.byElementPredicate((x) => x == e)).getSemanticsData()).where((d) => d.role != SemanticsRole.menu);
    expect(button.any((d) => d.flagsCollection.isExpanded == Tristate.isTrue), isTrue);
    handle.dispose();
  });

  testWidgets('another destination pressed while open closes it and goes there', (tester) async {
    final s = await _pump(tester, const _Shell());
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(_tile('Me')));
    await tester.pumpAndSettle();
    expect(s.active, 'me');
    expect(_menu, findsNothing);
  });

  testWidgets('stays on screen: every position, 320 wide, right to left, large text', (tester) async {
    for (final width in [320.0, 390.0, 1440.0]) {
      for (final dir in TextDirection.values) {
        for (final text in [1.0, 2.0]) {
          for (final floating in [true, false]) {
            for (final at in [0, 2, 4]) {
              await tester.pumpWidget(const SizedBox());
              await _pump(tester, _Shell(at: at, floating: floating), size: Size(width, 700), dir: dir, text: text);
              await tester.tapAt(tester.getCenter(_new));
              await tester.pumpAndSettle();
              final why = '$width $dir x$text floating $floating at $at';
              expect(tester.takeException(), isNull, reason: why);
              final menu = tester.getRect(_menu), button = tester.getRect(_tile('New'));
              expect(menu.left, greaterThanOrEqualTo(12 - 0.01), reason: why);
              expect(menu.right, lessThanOrEqualTo(width - 12 + 0.01), reason: why);
              expect(menu.top, greaterThanOrEqualTo(0), reason: why);
              // Over its button.
              expect(menu.left < button.center.dx && button.center.dx < menu.right, isTrue, reason: why);
            }
          }
        }
      }
    }
  });

  testWidgets('a short screen scrolls the choices instead of losing them', (tester) async {
    await _pump(tester, const _Shell(), size: const Size(390, 240), text: 2);
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(_menu).top, greaterThanOrEqualTo(12));
    await tester.scrollUntilVisible(find.text('Album for a client'), 40, scrollable: find.descendant(of: _menu, matching: find.byType(Scrollable)).first);
    await tester.tap(find.text('Album for a client'));
    expect((tester.state(find.byType(_Shell)) as _ShellState).chosen, hasLength(1));
  });

  testWidgets('without animations it fades, at full size from the start', (tester) async {
    await _pump(tester, const _Shell(), still: true);
    await tester.tap(_tile('New'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 50));
    final clip = tester.widgetList<ClipRRect>(find.ancestor(of: _menu, matching: find.byType(ClipRRect))).first;
    expect(clip.clipper!.getClip(tester.getSize(_menu)).outerRect.size, tester.getSize(_menu));
    final o = tester.widgetList<Opacity>(find.ancestor(of: _menu, matching: find.byType(Opacity))).first.opacity;
    expect(o, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(tester.widgetList<Opacity>(find.ancestor(of: _menu, matching: find.byType(Opacity))).first.opacity, 1);
    await _back(tester);
    expect(_menu, findsNothing);
  });

  testWidgets('goes away with its item, and with the page', (tester) async {
    var backs = 0;
    final s = await _pump(tester, _Shell(onPageBack: () => backs++));
    await tester.tap(_tile('New'));
    await tester.pumpAndSettle();
    // ignore: invalid_use_of_protected_member
    s.setState(() => s.items = s.items.where((i) => i.value != 'new').toList());
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    await _back(tester);
    expect(backs, 1);
    // ignore: invalid_use_of_protected_member
    s.setState(() => s.items = _items());
    await tester.pumpAndSettle();
    expect(_menu, findsNothing);
    await tester.tap(_tile('New'));
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pumpWidget(const UiApp(home: Text('Elsewhere')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('still opens after floating is switched', (tester) async {
    for (final floating in [true, false, true]) {
      await _pump(tester, _Shell(floating: floating));
      await tester.tapAt(tester.getCenter(_new));
      await tester.pumpAndSettle();
      expect(_menu, findsOneWidget, reason: 'floating $floating');
      await _back(tester);
      expect(_menu, findsNothing);
    }
  });

  testWidgets('floating: the website\'s pill, its size and its room', (tester) async {
    for (final (width, bar) in [(320.0, 296.0), (390.0, 366.0), (1440.0, 380.0)]) {
      await tester.pumpWidget(const SizedBox());
      await _pump(tester, const _Shell(), size: Size(width, 844), safe: const EdgeInsets.only(bottom: 34));
      final r = _bar(tester);
      expect(r.width, bar);
      expect(r.height, 56);
      expect(844 - r.bottom, 12 + 34);
      expect(r.center.dx, closeTo(width / 2, 0.01));
      expect(UiBottomNav.floatingSpace(tester.element(find.byType(_Shell))), 844 - r.top);
      final box = tester.widget<Container>(find.descendant(of: find.byType(UiBottomNav), matching: find.byType(Container)).first).decoration! as BoxDecoration;
      final t = uiThemeTokens[UiThemeName.light]!;
      expect(box.color!.a, closeTo(0.85, 0.001));
      expect(box.color!.withValues(alpha: 1), t.bg.withValues(alpha: 1));
      expect(box.borderRadius, BorderRadius.circular(28));
    }
    // Beside the pill the page takes the press.
    var taps = 0;
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _Shell(onPageTap: () => taps++), size: const Size(1440, 844));
    await tester.tapAt(const Offset(200, 800));
    expect(taps, 1);
  });
}

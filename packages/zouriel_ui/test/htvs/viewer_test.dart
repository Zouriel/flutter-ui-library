import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/htvs.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// A web view that remembers what it was asked and says what the test tells it to.
class FakeSurface extends UiHtvsSurface {
  FakeSurface(this.events);
  final UiHtvsSurfaceEvents events;
  final List<String> asked = [];
  final List<Object?> told = [];
  bool gone = false;
  int taps = 0;

  /// How many places the view is in now, and the most it ever was in: a real web view can only be in one.
  int places = 0, most = 0;

  @override
  Widget view() => _Placed(this, child: GestureDetector(key: const ValueKey('page'), behavior: HitTestBehavior.opaque, onTap: () => taps++, child: const SizedBox.expand()));
  @override
  Future<void> loadUri(Uri uri) async => asked.add('$uri');
  @override
  Future<void> loadHtml(String html) async => asked.add(html);
  @override
  Future<void> tell(Object? data) async => told.add(data);
  @override
  void dispose() => gone = true;
}

void main() {
  late FakeSurface page;
  late List<String> log;
  UiHtvsSurface make(UiHtvsSurfaceEvents e, Color _) => page = FakeSurface(e);
  setUp(() => log = []);

  // The spinner never settles, so a test pumps by hand.
  Future<void> show(WidgetTester tester, Widget child, {UiThemeName theme = UiThemeName.dark}) async {
    tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UiApp(theme: theme, home: Center(child: SizedBox(width: 320, height: 480, child: child))));
    await tester.pump();
  }

  UiHtvsViewer viewer({String? src, String? html = '<p>Once</p>', bool interactive = true, bool fullscreen = false, UiHtvsController? controller, ValueChanged<Uri>? onLink, ValueChanged<Object?>? onMessage}) => UiHtvsViewer(
    title: 'The story', src: src, html: html, interactive: interactive, fullscreen: fullscreen, controller: controller, surface: make,
    timeout: const Duration(seconds: 1), onLoaded: () => log.add('loaded'), onFailed: () => log.add('failed'), onLink: onLink, onMessage: onMessage,
  );

  testWidgets('shows the HTML when it has some, else the address, and starts again for another page', (tester) async {
    await show(tester, viewer(src: 'https://example.com/story/'));
    expect(page.asked, ['<p>Once</p>']);
    expect(find.byType(UiSpinner), findsOneWidget);
    page.events.onLoaded();
    page.events.onLoaded();
    await tester.pump();
    expect(find.byType(UiSpinner), findsNothing);
    expect(log, ['loaded']);
    final first = page;
    await show(tester, viewer(src: 'https://example.com/story/', html: null));
    expect(identical(first, page), isTrue);
    expect(page.asked.last, 'https://example.com/story/');
    expect(find.byType(UiSpinner), findsOneWidget);
    page.events.onLoaded();
    await tester.pump(const Duration(seconds: 2));
    expect(log, ['loaded', 'loaded']);
  });

  testWidgets('opens only web addresses', (tester) async {
    for (final ok in ['https://a.test/x', ' http://a.test ']) {
      expect(UiHtvsViewer.address(ok), isNotNull, reason: ok);
    }
    for (final no in ['javascript:alert(1)', 'JavaScript:alert(1)', 'data:text/html,<p>', 'file:///etc/hosts', '/r/abc', 'https://', '', null]) {
      expect(UiHtvsViewer.address(no), isNull, reason: '$no');
    }
    await show(tester, viewer(html: null, src: 'file:///etc/hosts'));
    await tester.pump();
    expect(page.asked, isEmpty);
    expect(log, ['failed']);
    expect(find.text("This page didn't open."), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.byKey(const ValueKey('page')), findsNothing);
  });

  testWidgets('gives up after the timeout, tries again, and still takes a page that comes late', (tester) async {
    await show(tester, viewer());
    await tester.pump(const Duration(milliseconds: 1001));
    expect(log, ['failed']);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(page.asked, hasLength(2));
    expect(find.byType(UiSpinner), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1001));
    page.events.onLoaded();
    await tester.pump();
    expect(log, ['failed', 'failed', 'loaded']);
    expect(find.text("This page didn't open."), findsNothing);
    // Once it is on screen, a part of it failing doesn't take it away.
    page.events.onFailed();
    await tester.pump();
    expect(log, ['failed', 'failed', 'loaded']);
  });

  testWidgets('hands links and messages to the app, and the app can answer', (tester) async {
    final links = <Uri>[], heard = <Object?>[], controller = UiHtvsController();
    await show(tester, viewer(controller: controller, onLink: links.add, onMessage: heard.add));
    page.events.onLoaded();
    page.events.onLink(Uri.parse('https://maps.test/'));
    page.events.onMessage({'page': 2});
    await controller.tell({'name': 'Aisha'});
    expect(controller.state, UiHtvsState.ready);
    expect(links.single.host, 'maps.test');
    expect(heard, [{'page': 2}]);
    expect(page.told, [{'name': 'Aisha'}]);
    controller.reload();
    await tester.pump();
    expect(page.asked, hasLength(2));
    await show(tester, const SizedBox());
    expect(page.gone, isTrue);
    await controller.tell('nobody');
    expect(page.told, hasLength(1));
  });

  testWidgets('is a picture when it is not interactive', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, viewer());
    page.events.onLoaded();
    await tester.pumpAndSettle();
    // What a screen reader really meets: a finder by label also sees what was there before.
    bool heard() => tester.semantics.simulatedAccessibilityTraversal().any((n) => n.label == 'The story');
    await tester.tap(find.byKey(const ValueKey('page')));
    expect(page.taps, 1);
    expect(heard(), isTrue);
    await show(tester, viewer(interactive: false));
    await tester.tap(find.byKey(const ValueKey('page')), warnIfMissed: false);
    expect(page.taps, 1);
    expect(heard(), isFalse);
    semantics.dispose();
  });

  testWidgets('goes full screen with the same page and comes back, by button or Escape', (tester) async {
    final semantics = tester.ensureSemantics();
    await show(tester, viewer(fullscreen: true));
    page.events.onLoaded();
    await tester.pumpAndSettle();
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    expect(tester.getSize(find.byKey(const ValueKey('page'))), const Size(320, 480));
    final first = page;
    for (final back in ['button', 'escape']) {
      await tester.tap(find.bySemanticsLabel('Fullscreen'));
      await tester.pumpAndSettle();
      // One web view, so one place at a time.
      expect(find.byKey(const ValueKey('page'), skipOffstage: false), findsOneWidget);
      expect(tester.getSize(find.byKey(const ValueKey('page'))), const Size(390, 844));
      if (back == 'button') {
        await tester.tap(find.bySemanticsLabel('Exit full screen'));
      } else {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      }
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(const ValueKey('page'))), const Size(320, 480));
    }
    expect(identical(first, page), isTrue);
    expect(page.asked, hasLength(1));
    // Not even while one screen slides over the other.
    expect(page.most, 1);
    expect(page.places, 1);
    semantics.dispose();
  });

  testWidgets('the full screen closes when the viewer goes away', (tester) async {
    await show(tester, viewer(fullscreen: true));
    page.events.onLoaded();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(UiIconButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page')), findsOneWidget);
    await show(tester, const Text('Home'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('page'), skipOffstage: false), findsNothing);
    expect(find.text('Home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('has a height of its own where its parent gives none', (tester) async {
    await pumpUi(tester, SingleChildScrollView(child: UiHtvsViewer(title: 'x', html: '<p>', surface: make, timeout: Duration.zero, maxHeight: 300, loading: const SizedBox())));
    expect(tester.getSize(find.byType(UiHtvsViewer)).height, 300);
  });

  testWidgets('golden: failed, with the full screen button', (tester) async {
    await expectThemedGolden(tester, 'htvs_viewer', (context) => SizedBox(
      height: 260,
      child: UiHtvsViewer(title: 'x', html: '<p>', surface: (e, _) => _Refuses(e), fullscreen: true),
    ));
  });
}

class _Placed extends StatefulWidget {
  const _Placed(this.page, {required this.child});
  final FakeSurface page;
  final Widget child;
  @override
  State<_Placed> createState() => _PlacedState();
}

class _PlacedState extends State<_Placed> {
  @override
  void initState() {
    super.initState();
    final p = widget.page;
    if (++p.places > p.most) p.most = p.places;
  }

  @override
  void dispose() {
    widget.page.places--;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _Refuses extends FakeSurface {
  _Refuses(super.events);
  @override
  Future<void> loadHtml(String html) async => throw StateError('no');
}

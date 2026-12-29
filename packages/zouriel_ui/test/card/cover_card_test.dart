import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

void main() {
  late List<String> went;
  setUp(() => went = []);

  Widget scoped(Widget child) => UiLinkScope(navigate: went.add, child: SizedBox(width: 180, child: child));

  testWidgets('the cover and title follow href, the creator its own, and the action neither', (tester) async {
    var saved = 0, activated = 0;
    await pumpUi(
      tester,
      scoped(UiCoverCard(
        title: 'The Tide Keeper',
        href: '/s/tide',
        creator: 'Mira Sol',
        creatorHref: '/u/mira',
        meta: const ['12 chapters', '3.4K reads'],
        badge: 'New',
        coverAction: UiButton(label: 'Save', size: UiSize.sm, onPressed: () => saved++),
        onActivate: () => activated++,
      )),
    );
    expect(find.text('12 chapters · 3.4K reads'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    await tester.tap(find.text('The Tide Keeper'));
    expect(went, ['/s/tide']);
    await tester.tap(find.text('Mira Sol'));
    expect(went, ['/s/tide', '/u/mira']);
    await tester.tap(find.text('Save'));
    expect(saved, 1);
    expect(went.length, 2);
    expect(activated, 0);
  });

  testWidgets('without an href it is a button that calls onActivate; the title stops at two lines', (tester) async {
    var activated = 0;
    await pumpUi(tester, scoped(UiCoverCard(title: 'A very long title about a lighthouse, a ferry and what happened between them', onActivate: () => activated++)));
    final title = tester.widget<Text>(find.textContaining('A very long title'));
    expect(title.maxLines, 2);
    await tester.tap(find.byType(AspectRatio));
    expect(activated, 1);
    expect(went, isEmpty);
  });

  testWidgets('keeps the cover ratio, draws progress clamped to 0-100 and says it', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, scoped(const UiCoverCard(title: 'Paper Moon', progress: 140)));
    final size = tester.getSize(find.byType(AspectRatio));
    expect(size, const Size(180, 270));
    expect(tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox)).widthFactor, 1);
    expect(find.bySemanticsLabel(RegExp('100% done')), findsOneWidget);
    await pumpUi(tester, scoped(const UiCoverCard(title: 'Paper Moon')));
    expect(find.byType(FractionallySizedBox), findsNothing);
    handle.dispose();
  });

  testWidgets('loading shows skeletons and nothing to press', (tester) async {
    await tester.pumpWidget(UiApp(home: Align(alignment: Alignment.topLeft, child: scoped(const UiCoverCard(title: 'Loading', loading: true)))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(UiSkeleton), findsNWidgets(3));
    expect(find.byType(UiInteractive), findsNothing);
    expect(find.text('Loading'), findsNothing);
  });

  testWidgets('the grid shows two columns on a phone, more when there is room for min', (tester) async {
    Future<int> columns(double width, {double min = 160}) async {
      await pumpUi(tester, SizedBox(width: width, child: UiCoverGrid(min: min, children: [for (var i = 0; i < 8; i++) UiCoverCard(title: 'Story $i')])), size: Size(width, 2000));
      final top = tester.getTopLeft(find.byType(UiCoverCard).first).dy;
      return tester.widgetList(find.byType(UiCoverCard)).indexed.where((e) => tester.getTopLeft(find.byType(UiCoverCard).at(e.$1)).dy == top).length;
    }

    expect(await columns(288), 2);
    expect(await columns(358), 2);
    expect(await columns(720), 4);
    expect(await columns(720, min: 300), 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('has labelled targets', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, scoped(const UiCoverCard(title: 'The Tide Keeper', href: '/s', creator: 'Mira', creatorHref: '/u')));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('golden', (tester) async {
    await expectThemedGolden(tester, 'cover_card_artsies', themes: const [UiThemeName.artsies, UiThemeName.artsiesDark], height: 640, (context) {
      return const UiCoverGrid(children: [
        UiCoverCard(title: 'The Tide Keeper', creator: 'Mira Sol', meta: ['12 chapters', '3.4K reads'], badge: 'New', progress: 40, colors: [Color(0xff3a1d8f), Color(0xffff4f8b)]),
        UiCoverCard(title: 'A very long title about a lighthouse and a ferry', creator: 'Ana Reyes', meta: ['1 chapter'], colors: [Color(0xff24124f), Color(0xff7a3cff)]),
        UiCoverCard(title: 'Paper Moon', progress: 100),
        UiCoverCard(title: 'Loading', loading: true),
      ]);
    });
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

Widget _shelf({int items = 8, String? href = '/trending', List<String>? went, double width = 390}) => UiLinkScope(
      navigate: (h) => went?.add(h),
      child: SizedBox(
        width: width,
        child: UiShelf(heading: 'Trending', description: 'This week', href: href, itemWidth: 150, children: [for (var i = 0; i < items; i++) UiCoverCard(title: 'Story $i')]),
      ),
    );

void main() {
  testWidgets('names the row, sizes its items and follows "See all"', (tester) async {
    final went = <String>[];
    await pumpUi(tester, _shelf(went: went));
    expect(find.text('Trending'), findsOneWidget);
    expect(tester.getSize(find.byType(UiCoverCard).first).width, 150);
    await tester.tap(find.text('See all'));
    expect(went, ['/trending']);
    await pumpUi(tester, _shelf(href: null));
    expect(find.text('See all'), findsNothing);
  });

  testWidgets('scrolls by touch, settles on an item and reaches the last one in full', (tester) async {
    await pumpUi(tester, _shelf());
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    await tester.drag(find.byType(SingleChildScrollView), const Offset(-200, 0));
    await tester.pumpAndSettle();
    expect(scroll.pixels % 162, closeTo(0, 1));
    expect(scroll.pixels, greaterThan(0));
    for (var i = 0; i < 6; i++) {
      await tester.fling(find.byType(SingleChildScrollView), const Offset(-300, 0), 2000);
      await tester.pumpAndSettle();
    }
    expect(scroll.pixels, scroll.maxScrollExtent);
    expect(tester.getTopRight(find.byType(UiCoverCard).last).dx, lessThanOrEqualTo(390));
    expect(tester.takeException(), isNull);
  });

  testWidgets('has no arrows on touch screens', (tester) async {
    await pumpUi(tester, _shelf());
    expect(find.byType(UiIconButton), findsNothing);
  });

  testWidgets('with a mouse, shows an arrow only where there is somewhere to go', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    Finder arrow(String label) => find.byWidgetPredicate((w) => w is UiIconButton && w.label == label);
    await pumpUi(tester, _shelf());
    expect(arrow('Scroll back'), findsNothing);
    expect(arrow('Scroll forward'), findsOneWidget);
    await tester.tap(arrow('Scroll forward'));
    await tester.pumpAndSettle();
    expect(arrow('Scroll back'), findsOneWidget);
    for (var i = 0; i < 6 && arrow('Scroll forward').evaluate().isNotEmpty; i++) {
      await tester.tap(arrow('Scroll forward'));
      await tester.pumpAndSettle();
    }
    expect(arrow('Scroll forward'), findsNothing);
    await pumpUi(tester, _shelf(items: 1));
    await tester.pumpAndSettle();
    expect(find.byType(UiIconButton), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('golden', (tester) async {
    await expectThemedGolden(tester, 'shelf_artsies', themes: const [UiThemeName.artsies, UiThemeName.artsiesDark], height: 440, (context) {
      return const UiShelf(heading: 'Trending this week', description: 'What people are reading', href: '/t', itemWidth: 150, children: [
        UiCoverCard(title: 'The Tide Keeper', creator: 'Mira Sol', colors: [Color(0xff3a1d8f), Color(0xffff4f8b)]),
        UiCoverCard(title: 'Paper Moon', creator: 'Ana Reyes', colors: [Color(0xffff4f8b), Color(0xffffb21c)]),
        UiCoverCard(title: 'North of the Reef', creator: 'Tom Baker'),
      ]);
    });
  });
}

import 'dart:ui' show GestureSettings, SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

const _gutter = 20.0;

Widget _grid(int cards, {UiPhotoGridVariant variant = UiPhotoGridVariant.columns, UiPhotoGridItemWidth? itemWidth, int columns = 3, double gutter = _gutter, List<Widget>? children, TextDirection dir = TextDirection.ltr}) {
  final kids = children ?? [for (var i = 0; i < cards; i++) UiPhotoCard(size: UiPhotoCardSize.tall, title: 'Card $i', onTap: () {})];
  return Directionality(
    textDirection: dir,
    child: Padding(
      padding: EdgeInsets.all(gutter),
      child: itemWidth == null
          ? UiPhotoGrid(variant: variant, columns: columns, label: 'Beach weddings', gutter: gutter, children: kids)
          : UiPhotoGrid(variant: variant, columns: columns, label: 'Beach weddings', gutter: gutter, itemWidth: itemWidth, children: kids),
    ),
  );
}

Rect _card(WidgetTester tester, int i) => tester.getRect(find.byType(UiPhotoCard).at(i));
ScrollPosition _row(WidgetTester tester) => tester.state<ScrollableState>(find.byType(Scrollable)).position;

void main() {
  for (final width in [320.0, 390.0, 430.0]) {
    for (final cards in [1, 3, 5]) {
      testWidgets('$cards cards on a $width phone: 44% wide, from the page edge to the page edge', (tester) async {
        await pumpUi(tester, _grid(cards, itemWidth: const UiPhotoGridItemWidth.percent(44)), size: Size(width, 844));
        final content = width - 2 * _gutter;
        final first = _card(tester, 0);
        expect(first.left, _gutter);
        expect(first.width, moreOrLessEquals(content * 0.44, epsilon: 0.01));
        expect(first.height, greaterThanOrEqualTo(360));
        final row = _row(tester);
        if (cards == 1) {
          expect(row.maxScrollExtent, 0);
        } else {
          row.jumpTo(row.maxScrollExtent);
          await tester.pumpAndSettle();
          expect(_card(tester, cards - 1).right, moreOrLessEquals(width - _gutter, epsilon: 0.01));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('72% without itemWidth, or with one that makes no sense; a length is a length; never wider than the page', (tester) async {
    for (final (value, expected) in [
      (null, 0.72 * 350),
      (const UiPhotoGridItemWidth.percent(0), 0.72 * 350),
      (const UiPhotoGridItemWidth.percent(-20), 0.72 * 350),
      (const UiPhotoGridItemWidth.px(double.nan), 0.72 * 350),
      (const UiPhotoGridItemWidth.px(double.infinity), 0.72 * 350),
      (const UiPhotoGridItemWidth.px(160), 160.0),
      (const UiPhotoGridItemWidth.px(900), 350.0),
      (const UiPhotoGridItemWidth.percent(140), 350.0),
    ]) {
      for (final variant in [UiPhotoGridVariant.row, UiPhotoGridVariant.columns]) {
        await pumpUi(tester, _grid(3, variant: variant, itemWidth: value));
        expect(_card(tester, 0).width, moreOrLessEquals(expected, epsilon: 0.01), reason: '${value?.percent} ${value?.px}');
      }
    }
  });

  testWidgets('from 768 the width changes nothing: equal columns, no scrolling', (tester) async {
    for (final value in [null, const UiPhotoGridItemWidth.percent(44)]) {
      await pumpUi(tester, _grid(5, itemWidth: value), size: const Size(768, 900));
      expect(find.byType(Scrollable), findsNothing);
      const w = (768 - 40 - 40) / 3;
      expect(_card(tester, 0).width, moreOrLessEquals(w, epsilon: 0.01));
      expect(_card(tester, 1).left, moreOrLessEquals(20 + w + 20, epsilon: 0.01));
      expect(_card(tester, 3).left, 20);
      expect(_card(tester, 3).top, _card(tester, 0).bottom + 20);
    }
  });

  for (final dir in TextDirection.values) {
    for (final value in const [UiPhotoGridItemWidth.percent(72), UiPhotoGridItemWidth.percent(60), UiPhotoGridItemWidth.percent(44)]) {
      testWidgets('every card reached with Tab, there and back, rests fully in view (${value.percent}%, ${dir.name})', (tester) async {
        FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
        addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
        await pumpUi(tester, _grid(5, itemWidth: value, dir: dir));
        Future<void> check(int i) async {
          await tester.pumpAndSettle();
          final node = FocusManager.instance.primaryFocus!;
          final card = _card(tester, i);
          expect(node.rect.center.dx, moreOrLessEquals(card.center.dx, epsilon: 1), reason: 'card $i has the focus');
          expect(card.left, greaterThanOrEqualTo(_gutter - 1), reason: 'card $i');
          expect(card.right, lessThanOrEqualTo(390 - _gutter + 1), reason: 'card $i');
        }

        for (var i = 0; i < 5; i++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await check(i);
        }
        for (var i = 3; i >= 0; i--) {
          await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          await check(i);
        }
      });
    }
  }

  testWidgets('the clip leaves room for the focus ring and reaches the page edges', (tester) async {
    await pumpUi(tester, _grid(3, gutter: 16));
    final clip = tester.widget<ClipRect>(find.descendant(of: find.byType(UiPhotoGrid), matching: find.byType(ClipRect)).first);
    expect(clip.clipper!.getClip(const Size(358, 360)), const Rect.fromLTRB(-16, -8, 374, 368));
    expect(tester.widget<SingleChildScrollView>(find.byType(SingleChildScrollView)).clipBehavior, Clip.none);
  });

  testWidgets('a swipe rests on a card, a short flick moves on by one, also after the width changes', (tester) async {
    tester.view.gestureSettings = GestureSettings(physicalTouchSlop: 8 * tester.view.devicePixelRatio);
    for (final value in const [UiPhotoGridItemWidth.percent(72), UiPhotoGridItemWidth.percent(44)]) {
      await pumpUi(tester, _grid(5, itemWidth: value));
      _row(tester).jumpTo(0);
      await tester.pumpAndSettle();
      final step = 350 * value.percent! / 100 + 12;
      await tester.timedDrag(find.text('Card 0'), Offset(-step * 0.7, 0), const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(_row(tester).pixels, moreOrLessEquals(step, epsilon: 1));
      await tester.fling(find.text('Card 1'), const Offset(-100, 0), 800);
      await tester.pumpAndSettle();
      expect(_row(tester).pixels, moreOrLessEquals(2 * step, epsilon: 1));
    }
  });

  testWidgets('a named list of items, each with its button', (tester) async {
    final handle = tester.ensureSemantics();
    for (final size in const [Size(390, 844), Size(1000, 844)]) {
      await pumpUi(tester, _grid(3), size: size);
      final list = tester.getSemantics(find.byWidgetPredicate((w) => w is Semantics && w.properties.role == SemanticsRole.list));
      expect(list.label, 'Beach weddings');
      expect(list.role, SemanticsRole.list);
      var items = 0;
      list.visitChildren((n) {
        expect(n.role, SemanticsRole.listItem);
        items++;
        return true;
      });
      expect(items, 3);
      expect(find.semantics.byLabel('Card 0'), findsOne);
    }
    handle.dispose();
  });

  testWidgets('cards in a row share the tallest one\'s height, a stacked card\'s link line at the bottom', (tester) async {
    for (final size in const [Size(390, 844), Size(1000, 844)]) {
      await pumpUi(
        tester,
        _grid(0, itemWidth: const UiPhotoGridItemWidth.percent(44), children: [
          UiPhotoCard(layout: UiPhotoCardLayout.stacked, title: 'Short', linkLabel: 'Go one', onTap: () {}),
          UiPhotoCard(layout: UiPhotoCardLayout.stacked, title: 'Long', description: 'A longer line about it that runs on over a few lines of its own', linkLabel: 'Go two', onTap: () {}),
          UiPhotoCard(title: 'Photo', kicker: 'New', size: UiPhotoCardSize.sm, onTap: () {}),
        ]),
        size: size,
      );
      expect(_card(tester, 0).height, _card(tester, 1).height);
      expect(_card(tester, 2).height, _card(tester, 1).height);
      expect(tester.getBottomLeft(find.text('Go one')).dy, tester.getBottomLeft(find.text('Go two')).dy);
      expect(tester.getTopLeft(find.text('New')).dy, lessThan(_card(tester, 2).top + 30));
    }
  });

  testWidgets('bento and mosaic place their cards as the web does', (tester) async {
    List<Widget> bento() => [
          for (final s in [UiPhotoCardSize.xl, UiPhotoCardSize.md, UiPhotoCardSize.md, UiPhotoCardSize.sm, UiPhotoCardSize.sm, UiPhotoCardSize.sm]) UiPhotoCard(size: s, title: s.name),
        ];
    await pumpUi(tester, SingleChildScrollView(child: _grid(0, variant: UiPhotoGridVariant.bento, children: bento())));
    expect([for (var i = 0; i < 6; i++) _card(tester, i).width], [350, 350, 350, 169, 169, 350]);
    await pumpUi(tester, SingleChildScrollView(child: _grid(0, variant: UiPhotoGridVariant.bento, children: bento())), size: const Size(1000, 844));
    expect(_card(tester, 0).width, 960);
    expect(_card(tester, 1).width, moreOrLessEquals((960 - 12) / 2, epsilon: 0.01));
    expect(_card(tester, 3).width, moreOrLessEquals((960 - 24) / 3, epsilon: 0.01));
    expect(_card(tester, 5).top, _card(tester, 3).top);

    final four = [for (var i = 0; i < 4; i++) UiPhotoCard(title: 'Tile $i')];
    await pumpUi(tester, SingleChildScrollView(child: _grid(0, variant: UiPhotoGridVariant.mosaic, children: four)));
    expect([for (var i = 0; i < 4; i++) _card(tester, i).width], [350, 169, 169, 350]);
    await pumpUi(tester, _grid(0, variant: UiPhotoGridVariant.mosaic, children: four), size: const Size(1000, 844));
    expect([for (var i = 0; i < 4; i++) _card(tester, i).height], [600, 280, 280, 300]);
    expect(_card(tester, 3).left, _card(tester, 1).left);
    expect(_card(tester, 3).right, 980);
    expect(tester.takeException(), isNull);
  });
}

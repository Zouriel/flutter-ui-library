import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

Rect _surface(WidgetTester t) => t.getRect(find.descendant(of: find.byType(UiFloatingPanel), matching: find.byType(DecoratedBox)).first);

void main() {
  const size = Size(1200, 800);
  Future<void> pump(WidgetTester tester, UiFloatingPanel panel) =>
      pumpUi(tester, SizedBox.fromSize(size: size, child: Stack(children: [const SizedBox.expand(), panel])), size: size);

  testWidgets('at a side: 300 wide, 16 in, its full height when stretched, and clear of what else is there', (tester) async {
    await pump(tester, const UiFloatingPanel(placement: UiFloatingPanelPlacement.right, heading: 'Text', child: Text('Body')));
    expect(_surface(tester).topRight, const Offset(1184, 16));
    expect(_surface(tester).width, 300);
    expect(_surface(tester).height, lessThan(200));
    await pump(tester, const UiFloatingPanel(placement: UiFloatingPanelPlacement.left, stretch: true, margin: 12, insets: EdgeInsets.fromLTRB(80, 56, 0, 100), child: Text('Body')));
    expect(_surface(tester), const Rect.fromLTRB(92, 68, 392, 688));
  });

  testWidgets('the header folds and closes it; the content scrolls between it and the footer', (tester) async {
    var closed = 0;
    final folds = <bool>[];
    await pump(
      tester,
      UiFloatingPanel(
        placement: UiFloatingPanelPlacement.right,
        heading: 'Layers',
        collapsible: true,
        onCollapsedChanged: folds.add,
        onClose: () => closed++,
        footer: const Text('Foot'),
        child: Column(children: [for (var i = 0; i < 60; i++) SizedBox(height: 30, child: Text('Row $i'))]),
      ),
    );
    final s = _surface(tester);
    expect(s.height, 768);
    expect(tester.getRect(find.text('Foot')).bottom, lessThan(s.bottom));
    await tester.drag(find.text('Row 5'), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Layers')).dy, lessThan(s.top + 48));
    expect(tester.getTopLeft(find.text('Row 5')).dy, lessThan(s.top));
    Finder button(String l) => find.byWidgetPredicate((w) => w is UiIconButton && w.label == l);
    await tester.tap(button('Collapse'));
    await tester.pumpAndSettle();
    expect(folds, [true]);
    expect(find.text('Foot'), findsNothing);
    expect(_surface(tester).height, lessThan(60));
    await tester.tap(button('Expand'));
    await tester.pumpAndSettle();
    expect(find.text('Foot'), findsOneWidget);
    await tester.tap(button('Close'));
    expect(closed, 1);
  });

  testWidgets('its inner edge resizes it, within its limits, and says so once at the end', (tester) async {
    final ends = <double>[];
    await pump(tester, UiFloatingPanel(placement: UiFloatingPanelPlacement.right, stretch: true, resizable: true, heading: 'P', maxSize: 500, onResizeEnd: ends.add, child: const Text('Body')));
    final edge = Offset(_surface(tester).left - 2, 400);
    final g = await tester.startGesture(edge);
    await g.moveBy(const Offset(-30, 0));
    await g.moveBy(const Offset(-70, 0));
    await tester.pump();
    expect(_surface(tester).width, closeTo(400, 20));
    expect(_surface(tester).right, 1184);
    await g.moveBy(const Offset(-400, 0));
    await tester.pump();
    expect(_surface(tester).width, 500);
    expect(ends, isEmpty);
    await g.up();
    await tester.pumpAndSettle();
    expect(ends, [500]);
  });

  testWidgets('a panel at the bottom takes a height, and tells what it covers', (tester) async {
    final covers = <double>[];
    UiFloatingPanel at(double? size, [bool folded = false]) =>
        UiFloatingPanel(maxWidth: 4000, stretch: true, resizable: true, heading: 'Timeline', size: size, collapsible: true, collapsed: folded, onCoverChanged: covers.add, child: const Text('Body'));
    await pump(tester, at(260));
    expect(_surface(tester), const Rect.fromLTRB(16, 524, 1184, 784));
    expect(covers.last, 276);
    await pump(tester, at(5000));
    // Never more than there is room for, whatever is asked.
    expect(_surface(tester).height, 640);
    await pump(tester, at(260, true));
    expect(covers.last, lessThan(80));
  });

  testWidgets('a section title as written, and its ? explains on hover and on a tap', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await pumpUi(tester, const SizedBox(width: 300, child: UiPanelSection(title: 'Line spacing', titleCase: UiTitleCase.sentence, tip: 'Room between lines.', child: Text('Body'))));
    expect(find.text('Line spacing'), findsOneWidget);
    final help = find.byWidgetPredicate((w) => w is Semantics && w.properties.label == 'About Line spacing');
    expect(help, findsOneWidget);
    expect(find.text('Room between lines.'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(help));
    await tester.pumpAndSettle();
    expect(find.text('Room between lines.'), findsOneWidget);
    await mouse.moveTo(const Offset(5, 500));
    await tester.pumpAndSettle();
    expect(find.text('Room between lines.'), findsNothing);
    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.text('Room between lines.'), findsOneWidget);
    // It explains; it doesn't fold the section.
    expect(find.text('Body'), findsOneWidget);
    await tester.tap(help);
    await tester.pumpAndSettle();
    expect(find.text('Room between lines.'), findsNothing);
    await mouse.removePointer();
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('a choice grid takes its picture shape', (tester) async {
    Future<double> ratio([double? r]) async {
      const options = [UiChoice(value: 1, label: 'A')];
      Widget art(BuildContext context, UiChoice<int> item, bool on) => const SizedBox.expand();
      await pumpUi(tester, SizedBox(width: 300, child: r == null ? UiChoiceGrid<int>(options: options, value: 1, tileBuilder: art) : UiChoiceGrid<int>(options: options, value: 1, tileBuilder: art, tileRatio: r)));
      return tester.getSize(find.byType(AspectRatio).first).aspectRatio;
    }

    expect(await ratio(), closeTo(1.4, 0.01));
    expect(await ratio(390 / 844), closeTo(390 / 844, 0.01));
  });

  testWidgets('a draggable choice is lifted by a long press, a disabled one never', (tester) async {
    final dropped = <int>[], picked = <int>[];
    await pumpUi(
      tester,
      SizedBox(
        width: 300,
        child: Column(children: [
          UiChoiceGrid<int>(
            value: 0,
            draggable: true,
            options: const [UiChoice(value: 1, label: 'Solid'), UiChoice(value: 2, label: 'Outline', disabled: true)],
            onPicked: (c) => picked.add(c.value),
          ),
          DragTarget<UiChoice<int>>(onAcceptWithDetails: (d) => dropped.add(d.data.value), builder: (_, _, _) => const SizedBox(key: ValueKey('stage'), width: 300, height: 200)),
        ]),
      ),
    );
    for (final name in ['Solid', 'Outline']) {
      final g = await tester.startGesture(tester.getCenter(find.text(name)));
      await tester.pump(const Duration(milliseconds: 600));
      await g.moveTo(tester.getCenter(find.byKey(const ValueKey('stage'))));
      await tester.pump();
      await g.up();
      await tester.pumpAndSettle();
    }
    expect(dropped, [1]);
    expect(picked, isEmpty);
    await tester.tap(find.text('Solid'));
    expect(picked, [1]);
  });

  testWidgets('a phone without its bezel is rounded, shadow and screen alike', (tester) async {
    BorderRadiusGeometry corner(WidgetTester t) => (t.widget<Container>(find.descendant(of: find.byType(UiDeviceFrame), matching: find.byType(Container)).first).decoration! as BoxDecoration).borderRadius!;
    await pumpUi(tester, const SizedBox(width: 200, height: 400, child: UiDeviceFrame(bezel: false, cornerRadius: 24, child: SizedBox())));
    expect(corner(tester), BorderRadius.circular(24));
    expect(tester.widget<ClipRRect>(find.descendant(of: find.byType(UiDeviceFrame), matching: find.byType(ClipRRect)).first).borderRadius, BorderRadius.circular(24));
    await pumpUi(tester, const SizedBox(width: 200, height: 400, child: UiDeviceFrame(cornerRadius: 30, child: SizedBox())));
    expect(corner(tester), BorderRadius.circular(42));
    await pumpUi(tester, const SizedBox(width: 200, height: 400, child: UiDeviceFrame(child: SizedBox())));
    expect(corner(tester), BorderRadius.circular(54));
  });

  testWidgets('golden: a floating properties panel', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await expectThemedGolden(tester, 'floating_panel_side', width: 420, height: 380, (context) => Stack(children: [
          Positioned.fill(child: ColoredBox(color: context.ui.surfaceSubtle)),
          UiFloatingPanel(
            placement: UiFloatingPanelPlacement.right,
            margin: 12,
            heading: 'Text',
            collapsible: true,
            resizable: true,
            flush: true,
            onClose: () {},
            footer: UiButton(onPressed: () {}, child: const Text('Animate')),
            child: const Column(mainAxisSize: MainAxisSize.min, children: [
              UiPanelSection(title: 'Font', titleCase: UiTitleCase.sentence, tip: 'What it is written in.', child: Text('Cormorant')),
              UiPanelSection(title: 'Spacing', divider: false, badge: '2', tip: 'Room.', child: Text('Letters and lines')),
            ]),
          ),
        ]));
    debugDefaultTargetPlatformOverride = null;
  });
}

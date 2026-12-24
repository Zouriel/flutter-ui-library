import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/design_tools_page.dart';
import 'package:zouriel_ui_showcase/pages/editor_section.dart';

Future<void> _editor(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const UiApp(home: SingleChildScrollView(child: Padding(padding: EdgeInsets.all(12), child: EditorShellDemo()))));
  await tester.pumpAndSettle();
}

UiBox _box(WidgetTester tester) => tester.widget<UiTransformBox>(find.byType(UiTransformBox)).box;

Future<void> _drag(WidgetTester tester, Offset from, Offset by) async {
  final g = await tester.startGesture(from);
  for (var i = 0; i < 5; i++) {
    await g.moveBy(by / 5);
    await tester.pump(const Duration(milliseconds: 16));
  }
  await g.up();
  await tester.pumpAndSettle();
}

void main() {
  for (final size in const [Size(1200, 900), Size(390, 900)]) {
    testWidgets('editor demo at ${size.width.round()}: rail, toolbar, and a tiny object at 800%', (tester) async {
      await _editor(tester, size);
      expect(tester.takeException(), isNull);
      expect(find.byType(UiToolRail), findsOneWidget);
      expect(find.byType(UiFloatingToolbar), findsOneWidget);
      expect(find.byType(UiFloatingPanel), size.width > 640 ? findsOneWidget : findsNothing);

      await tester.tap(find.text('Dot').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('800%'));
      await tester.pumpAndSettle();
      final before = _box(tester);
      expect((before.w, before.h), (6, 6));
      // Its middle is on screen, and dragging it 40px moves it 5 units, without resizing it.
      final host = tester.renderObject<RenderBox>(find.byType(UiTransformBox)).parent! as RenderBox;
      final centre = host.localToGlobal(Offset(before.x + 3, before.y + 3) * 8);
      await _drag(tester, centre, const Offset(40, 0));
      final after = _box(tester);
      expect(after.x - before.x, closeTo(5, 3));
      expect(after.x, greaterThan(before.x));
      expect((after.w, after.h), (6, 6));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('editor demo: the star opens for its points and closes again', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await _editor(tester, const Size(1200, 900));
    await tester.tap(find.text('Star').first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Edit points'));
    await tester.pumpAndSettle();
    expect(find.byType(UiPathEditor), findsOneWidget);
    expect(find.byType(UiTransformBox), findsNothing);
    await tester.tap(find.bySemanticsLabel('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(UiPathEditor), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('sequencer demo: a group folds and opens', (tester) async {
    tester.view.physicalSize = const Size(1200, 30000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const UiApp(home: DesignToolsPage()));
    await tester.pump(const Duration(seconds: 1));
    final timeline = find.byType(UiSequencer).first;
    int rows() => tester.widget<UiSequencer>(timeline).rows.length;
    final all = rows();
    await tester.tap(find.descendant(of: timeline, matching: find.byWidgetPredicate((w) => w is UiInteractive && (w.semanticLabel ?? '').startsWith('Collapse '))));
    await tester.pump(const Duration(seconds: 1));
    expect(rows(), lessThan(all));
    await tester.tap(find.descendant(of: timeline, matching: find.byWidgetPredicate((w) => w is UiInteractive && (w.semanticLabel ?? '').startsWith('Expand '))));
    await tester.pump(const Duration(seconds: 1));
    expect(rows(), all);
  });
}

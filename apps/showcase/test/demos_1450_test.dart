import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/data_page.dart';

/// 0.145.0 showcase demo: a Pictures tab in the chat widget.
void main() {
  for (final width in [360.0, 390.0, 1440.0]) {
    testWidgets('the chat demo takes a Pictures tab in and out at $width', (tester) async {
      tester.view.physicalSize = Size(width, 1000) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const UiApp(home: DataPage()));
      await tester.pumpAndSettle();
      final stage = find.byKey(const ValueKey('chat-widget-stage'));
      await tester.scrollUntilVisible(stage, 400, scrollable: find.byType(Scrollable).first);

      Future<void> press(Finder target) async {
        await Scrollable.ensureVisible(tester.element(target), alignment: 0.5);
        await tester.pump();
        await tester.tap(target);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      Finder inStage(Finder f) => find.descendant(of: stage, matching: f);
      await press(find.text('Add a Pictures tab'));
      await press(inStage(find.byWidgetPredicate((w) => w is UiInteractive && (w.semanticLabel?.startsWith('Open the demo assistant') ?? false))));
      expect(find.text('How can I help?').hitTestable(), findsOneWidget);
      await press(inStage(find.text('Pictures')));
      expect(find.text('Harbour at dawn').hitTestable(), findsOneWidget);
      expect(find.text('How can I help?').hitTestable(), findsNothing);
      await press(find.text('Take the tab out'));
      expect(find.text('Harbour at dawn'), findsNothing);
      expect(find.text('How can I help?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

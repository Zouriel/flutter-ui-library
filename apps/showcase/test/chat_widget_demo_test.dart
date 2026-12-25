import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/data_page.dart';

void main() {
  for (final size in const [Size(390, 844), Size(1280, 900)]) {
    testWidgets('the live chat widget opens, lifts over a sheet and shows it is working (${size.width.round()})', (tester) async {
      tester.view.physicalSize = size * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const UiApp(home: DataPage()));
      await tester.pumpAndSettle();
      final stage = find.byKey(const ValueKey('chat-widget-stage'));
      final page = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(stage, 400, scrollable: page);
      final launcher = find.descendant(of: stage, matching: find.byWidgetPredicate((w) => w is UiInteractive && (w.semanticLabel?.startsWith('Open the demo assistant') ?? false)));
      final low = tester.getRect(stage).bottom - tester.getRect(launcher).bottom;

      Future<void> press(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }

      await press('Open a sheet below');
      expect(tester.getRect(stage).bottom - tester.getRect(launcher).bottom, greaterThan(low + 100));
      await press('Start working');
      expect(find.byKey(const ValueKey('ui-chat-launcher-ring')), findsOneWidget);
      await tester.ensureVisible(launcher);
      await tester.pump();
      await tester.tap(launcher);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('How can I help?'), findsOneWidget);

      // A new message, twice in the same words: beside the launcher, then only the badge.
      final preview = find.byKey(const ValueKey('ui-chat-preview'));
      for (final unread in ['2', '3']) {
        await press('A new message');
        expect(preview, findsOneWidget);
        expect(tester.getRect(stage).contains(tester.getRect(preview).topLeft), isTrue);
        expect(find.descendant(of: stage, matching: find.text(unread)), findsNothing);
        for (var i = 0; i < 70; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(preview, findsNothing);
        expect(find.descendant(of: stage, matching: find.text(unread)), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    });
  }
}

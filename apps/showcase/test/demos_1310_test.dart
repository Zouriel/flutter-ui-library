import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/layout_page.dart';

void main() {
  testWidgets('scroll story demo: the pinned panel follows the step being read', (tester) async {
    tester.view.physicalSize = const Size(1200, 20000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const UiApp(home: LayoutPage()));
    await tester.pump(const Duration(seconds: 1));
    final story = find.byType(UiScrollStory);
    expect(find.descendant(of: story, matching: find.text('Ordered')), findsOneWidget);
    Scrollable.of(tester.element(story)).position.jumpTo(480);
    await tester.pump();
    await tester.pump();
    expect(find.descendant(of: story, matching: find.text('Ordered')), findsNothing);
    expect(find.descendant(of: story, matching: find.text('Packed')), findsNWidgets(2));
  });
}

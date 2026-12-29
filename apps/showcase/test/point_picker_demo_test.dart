import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui_showcase/pages/forms_choice_sections.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

void main() {
  testWidgets('the point picker demo moves a point in the scrolling page', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const UiApp(theme: UiThemeName.dark, home: SingleChildScrollView(child: FormsChoiceSections())));
    await tester.pump(const Duration(milliseconds: 300));
    final picker = find.byType(UiPointPicker);
    await tester.ensureVisible(picker);
    await tester.pump(const Duration(milliseconds: 300));
    final before = tester.widget<UiPointPicker>(picker).points[1];
    final at = tester.getCenter(find.descendant(of: picker, matching: find.text('2')));
    await tester.dragFrom(at, const Offset(30, 40));
    await tester.pump(const Duration(milliseconds: 300));
    final after = tester.widget<UiPointPicker>(picker).points[1];
    expect(after.x, greaterThan(before.x));
    expect(after.y, greaterThan(before.y));
    expect(find.textContaining('moves finished: 1'), findsOneWidget);
  });
}

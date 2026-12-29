import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/artsies_sections.dart';

/// 0.149.0 showcase demos: cover cards, shelf and comment thread.
void main() {
  for (final theme in [UiThemeName.artsies, UiThemeName.artsiesDark]) {
    for (final width in [320.0, 390.0, 1440.0]) {
      testWidgets('the demos fit at $width in ${theme.name}, and a comment can be posted', (tester) async {
        tester.view.physicalSize = Size(width, 4000) * tester.view.devicePixelRatio;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(UiApp(
          theme: theme,
          home: const SingleChildScrollView(child: Padding(padding: EdgeInsets.all(16), child: Column(children: [CoverCardsSection(), ShelfSection(), CommentThreadSection()]))),
        ));
        await tester.pump(const Duration(milliseconds: 500));
        final box = find.byKey(const ValueKey('ui-comment-box-'));
        await tester.ensureVisible(box);
        await tester.enterText(find.descendant(of: box, matching: find.byType(EditableText)), 'Lovely');
        await tester.pump();
        await tester.tap(find.descendant(of: box, matching: find.text('Post')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Lovely'), findsOneWidget);
        expect(tester.widget<EditableText>(find.descendant(of: box, matching: find.byType(EditableText))).controller.text, '');
      });
    }
  }
}

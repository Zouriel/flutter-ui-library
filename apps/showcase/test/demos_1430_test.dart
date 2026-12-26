import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/data_page.dart';

/// 0.143.0 showcase demo: the photo grid's card width on phones.
void main() {
  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('the photo grid demo fits and changes its card width at $width', (tester) async {
      tester.view.physicalSize = Size(width, 1200) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const UiApp(home: SingleChildScrollView(padding: EdgeInsets.all(16), child: PhotoGridDemo())));
      await tester.pumpAndSettle();
      double card() => tester.getSize(find.byType(UiPhotoCard).first).width;
      final content = width - 32;
      final wide = (content - 40) / 3;
      expect(card(), moreOrLessEquals(width < 768 ? content * 0.44 : wide, epsilon: 0.1));
      await tester.tap(find.text('72%'));
      await tester.pumpAndSettle();
      expect(card(), moreOrLessEquals(width < 768 ? content * 0.72 : wide, epsilon: 0.1));
      expect(tester.takeException(), isNull);
    });
  }
}

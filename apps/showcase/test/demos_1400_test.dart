import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/data_page.dart';

/// 0.140.0 showcase demo: the wide photo card, at phone and desktop widths, in both directions.
void main() {
  for (final width in [320.0, 390.0, 1440.0]) {
    for (final dir in TextDirection.values) {
      testWidgets('the photo cards lay out at $width, $dir', (tester) async {
        tester.view.physicalSize = Size(width, 2600) * tester.view.devicePixelRatio;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(UiApp(textDirection: dir, home: const SingleChildScrollView(padding: EdgeInsets.all(16), child: PhotoCardDemo())));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cards = find.byType(UiPhotoCard);
        expect(cards, findsNWidgets(5));
        for (var i = 0; i < 5; i++) {
          final card = tester.getRect(cards.at(i));
          expect(card.width, width - 32);
          expect(card.height, lessThanOrEqualTo(400));
          final title = tester.getRect(find.descendant(of: cards.at(i), matching: find.byKey(const ValueKey('ui-photo-card-title'))));
          expect(title.top, greaterThanOrEqualTo(card.top));
          expect(title.bottom, lessThan(card.bottom));
        }
        await tester.tap(find.byType(UiSwitch));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.descendant(of: cards.at(4), matching: find.byType(UiSkeleton)), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}

import 'dart:ui' show SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/docs/doc.dart';
import 'package:zouriel_ui_showcase/main.dart';

/// 0.142.0 showcase demo: the bottom bar's choices and its floating look, opened inside the real shell
/// (its drawer, top bar and scrolling page).
void main() {
  Finder menu() => find.byWidgetPredicate((w) => w is Semantics && w.properties.role == SemanticsRole.menu);

  for (final width in [320.0, 390.0, 1440.0]) {
    testWidgets('the bottom bar opens its choices in the shell at $width', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = Size(width, 844) * tester.view.devicePixelRatio;
      addTearDown(tester.view.reset);
      final themes = UiThemeController();
      var themeChanges = 0;
      themes.addListener(() => themeChanges++);
      await tester.pumpWidget(ShowcaseApp(controller: themes));
      await tester.pump(const Duration(seconds: 1));
      if (width < 1000) {
        await tester.tap(find.bySemanticsLabel('Open menu'));
        await tester.pump(const Duration(seconds: 1));
      }
      final side = width < 1000 ? find.byType(Scrollable).last : find.byType(Scrollable).first;
      final entry = find.descendant(of: side, matching: find.text('Navigation'));
      await tester.scrollUntilVisible(entry, 120, scrollable: side);
      await tester.ensureVisible(entry);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(entry);
      await tester.pump(const Duration(seconds: 1));

      final page = find.descendant(of: find.byType(DocPage), matching: find.byType(Scrollable)).first;
      final bars = find.byType(UiBottomNav);
      await tester.scrollUntilVisible(find.text('Floating'), 400, scrollable: page, maxScrolls: 200);
      final demo = bars.last;
      Finder tile() => find.descendant(of: demo, matching: find.text('New')).first;
      await tester.ensureVisible(demo);
      await tester.pump(const Duration(milliseconds: 500));

      for (final (floating, choices) in [(false, 2), (true, 3)]) {
        // Clear of the shell's top bar.
        for (final pick in [floating ? 'Floating' : 'Placed', '$choices choices']) {
          await Scrollable.ensureVisible(tester.element(find.text(pick)), alignment: 0.5);
          await tester.pump(const Duration(milliseconds: 500));
          await tester.tap(find.text(pick));
        }
        await tester.pump(const Duration(milliseconds: 500));
        await Scrollable.ensureVisible(tester.element(demo), alignment: 0.9);
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tapAt(tester.getCenter(tile()));
        await tester.pump();
        for (var i = 0; i < 60; i++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        expect(menu(), findsOneWidget);
        final card = tester.getRect(menu());
        expect(card.left, greaterThanOrEqualTo(12));
        expect(card.right, lessThanOrEqualTo(width - 12));
        expect(find.descendant(of: menu(), matching: find.byType(UiInteractive)), findsNWidgets(choices));
        // Back closes the blob, not the page.
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(seconds: 1));
        expect(menu(), findsNothing);
        expect(find.byType(DocPage), findsOneWidget);
        await tester.tapAt(tester.getCenter(tile()));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(seconds: 1));
        await tester.tap(find.text('Album for a client'));
        await tester.pump(const Duration(milliseconds: 16));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Chosen: album'), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
      expect(themeChanges, 0);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
      debugDefaultTargetPlatformOverride = null;
    });
  }
}

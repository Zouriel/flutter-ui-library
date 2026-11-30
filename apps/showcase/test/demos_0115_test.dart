import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/messenger_sections.dart';

/// 0.115.0 showcase demos: the contact channels' disabled SMS row (Sarah).

void main() {
  testWidgets('contact channels SMS: Sarah\'s disabled row in both layouts, with the reason and no Send', (tester) async {
    tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(UiApp(home: SingleChildScrollView(padding: const EdgeInsets.all(16), child: const ContactChannelsSmsSection())));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final sarah = find.byWidgetPredicate((w) => w is UiContactChannels && w.smsDisabled);
    expect(sarah, findsNWidgets(2));
    for (final e in sarah.evaluate()) {
      final card = find.byWidget(e.widget);
      expect(find.descendant(of: card, matching: find.text('SMS: Maldives numbers only')), findsOneWidget);
      for (final k in ['ui-contact-sms-send', 'ui-contact-sms-retry', 'ui-contact-sms-sent', 'ui-contact-sms-busy']) {
        expect(find.descendant(of: card, matching: find.byKey(ValueKey(k))), findsNothing);
      }
      final row = find.descendant(of: card, matching: find.byKey(const ValueKey('ui-contact-sms-row')));
      expect(tester.getSemantics(row), containsSemantics(label: 'SMS', hint: 'SMS: Maldives numbers only', hasEnabledState: true, isEnabled: false));
    }
    handle.dispose();
  });
}

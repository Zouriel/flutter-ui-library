import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/messenger_sections.dart';

/// 0.114.0 showcase demos: the contact channels' SMS row.

Future<void> _pump(WidgetTester tester, Widget section) async {
  tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(UiApp(home: SingleChildScrollView(padding: const EdgeInsets.all(16), child: section)));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('contact channels SMS: every state in both layouts; Retry and Send show a spinner, then the tick', (tester) async {
    await _pump(tester, const ContactChannelsSmsSection());
    expect(tester.takeException(), isNull);
    // 8 guests in four states, plus Sarah's disabled row (0.115.0) in each layout.
    expect(find.byKey(const ValueKey('ui-contact-sms-value')), findsNWidgets(10));
    expect(find.byKey(const ValueKey('ui-contact-sms-sent')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('ui-contact-sms-retry')), findsNWidgets(2));
    expect(find.byKey(const ValueKey('ui-contact-sms-send')), findsNWidgets(4));
    expect(find.byKey(const ValueKey('ui-contact-sms-busy')), findsNothing);
    expect(find.text("The number couldn't be reached."), findsNWidgets(2));
    // Nothing spins at rest, so the Data page can settle.
    await tester.pumpAndSettle();
    final retry = find.byKey(const ValueKey('ui-contact-sms-retry')).first;
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    await tester.pump();
    // Hassan's columns and compact cards share the retry state.
    expect(find.byKey(const ValueKey('ui-contact-sms-busy')), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byKey(const ValueKey('ui-contact-sms-retry')), findsNothing);
    expect(find.byKey(const ValueKey('ui-contact-sms-sent')), findsNWidgets(4));
    // Ibrahim (the last card): Send, the spinner, then the tick.
    final send = find.byKey(const ValueKey('ui-contact-sms-send')).last;
    await tester.ensureVisible(send);
    await tester.tap(send);
    await tester.pump();
    expect(find.byKey(const ValueKey('ui-contact-sms-busy')), findsNWidgets(2));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.byKey(const ValueKey('ui-contact-sms-busy')), findsNothing);
    expect(find.byKey(const ValueKey('ui-contact-sms-sent')), findsNWidgets(6));
    await tester.pumpAndSettle();
  });
}

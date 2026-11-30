import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../../helpers.dart';

// 0.114.0: the SMS row (a text the server sends, like the email). Twin of the Angular spec
// "ui-contact-channels SMS row".

const _apps = [
  UiMessengerChannel(app: UiMessengerApp.whatsapp, semanticLabel: 'Send to Aisha on WhatsApp'),
  UiMessengerChannel(app: UiMessengerApp.viber),
  UiMessengerChannel(app: UiMessengerApp.telegram),
];

Widget _card(Widget child, {double width = 390}) => SizedBox(width: width, child: Padding(padding: const EdgeInsets.all(16), child: child));

UiContactChannels _channels({
  UiContactLayout layout = UiContactLayout.columns,
  bool sms = true,
  String? phone = '+960 777 1234',
  UiSendStatus status = UiSendStatus.none,
  UiEmailStatus emailStatus = UiEmailStatus.none,
  String? tick,
  String? error,
  bool busy = false,
  String? label,
  String? value,
  List<UiMessengerChannel> messengers = _apps,
  List<String>? log,
}) =>
    UiContactChannels(
      layout: layout,
      email: 'aisha@example.com',
      emailStatus: emailStatus,
      phone: phone,
      messengers: messengers,
      sms: sms,
      smsStatus: status,
      smsTickLabel: tick,
      smsError: error,
      smsBusy: busy,
      smsLabel: label,
      smsValue: value,
      onEmailSend: () => log?.add('email-send'),
      onEmailRetry: () => log?.add('email-retry'),
      onSmsSend: () => log?.add('sms-send'),
      onSmsRetry: () => log?.add('sms-retry'),
      onMessengerPressed: (app) => log?.add(app.name),
    );

Rect _rect(WidgetTester tester, String key) => tester.getRect(find.byKey(ValueKey(key)));

List<Rect> _boxes(WidgetTester tester) => [
      for (final e in find.descendant(of: find.byKey(const ValueKey('ui-contact-messengers')), matching: find.byKey(const ValueKey('ui-messenger-box'))).evaluate())
        tester.getRect(find.byWidget(e.widget)),
    ];

void main() {
  testWidgets('absent by default, so existing uses are unchanged (both layouts)', (tester) async {
    for (final layout in UiContactLayout.values) {
      await pumpUi(tester, _card(UiContactChannels(layout: layout, email: 'a@b.c', phone: '+1 202 555 0123', messengers: _apps)));
      expect(find.byKey(const ValueKey('ui-contact-sms-value')), findsNothing, reason: '$layout');
      expect(find.byKey(const ValueKey('ui-contact-sms-status')), findsNothing, reason: '$layout');
      expect(find.text('SMS'), findsNothing);
    }
  });

  testWidgets('needs a phone as well as sms (both layouts)', (tester) async {
    for (final layout in UiContactLayout.values) {
      await pumpUi(tester, _card(_channels(layout: layout)));
      expect(find.byKey(const ValueKey('ui-contact-sms-value')), findsOneWidget, reason: '$layout');
      await pumpUi(tester, _card(_channels(layout: layout, phone: '')));
      expect(find.byKey(const ValueKey('ui-contact-sms-value')), findsNothing, reason: '$layout');
      await pumpUi(tester, _card(_channels(layout: layout, sms: false)));
      expect(find.byKey(const ValueKey('ui-contact-sms-value')), findsNothing, reason: '$layout');
    }
  });

  testWidgets('columns: under the buttons (8 below their boxes), label, value and status lined up with the email', (tester) async {
    for (final width in [390.0, 1440.0]) {
      await pumpUi(tester, _card(_channels(status: UiSendStatus.sent), width: width), size: Size(width, 844));
      final labels = [for (final e in find.byKey(const ValueKey('ui-contact-label')).evaluate()) tester.getRect(find.byWidget(e.widget))];
      expect(labels, hasLength(3));
      expect(find.text('SMS'), findsOneWidget);
      expect(find.text('Text message'), findsOneWidget);
      final emailValue = tester.getRect(find.byKey(const ValueKey('ui-contact-value')).first);
      final smsValue = _rect(tester, 'ui-contact-sms-value');
      expect(labels[2].left, labels[0].left);
      expect(labels[2].width, labels[0].width);
      expect(smsValue.left, emailValue.left);
      // The status cells end at the same x, so the SMS tick sits under the email's Send.
      expect(_rect(tester, 'ui-contact-sms-status').right, _rect(tester, 'ui-contact-status').right);
      // The web: .apps is 4 + 28 tall and the next row starts 8 under it (row-gap); rows are 32 tall,
      // their text centred.
      final boxes = _boxes(tester);
      final smsRowTop = smsValue.center.dy - 16;
      expect(smsRowTop - boxes.first.bottom, closeTo(8, 0.001), reason: '$width');
      expect(smsValue.top, greaterThan(boxes.first.bottom));
    }
  });

  testWidgets('columns: the messenger buttons keep their 44px hit areas above the SMS row', (tester) async {
    final log = <String>[];
    await pumpUi(tester, _card(_channels(log: log)));
    final boxes = _boxes(tester);
    // Inside every box, 3px above the first (badge room) and 3px below the last (its hit area).
    for (final b in boxes) {
      await tester.tapAt(b.center);
    }
    await tester.tapAt(Offset(boxes[0].center.dx, boxes[0].top - 3));
    await tester.tapAt(Offset(boxes[2].center.dx, boxes[2].bottom + 3));
    expect(log, ['whatsapp', 'viber', 'telegram', 'whatsapp', 'telegram']);
  });

  testWidgets('a long SMS label widens the label column for every row', (tester) async {
    await pumpUi(tester, _card(_channels(label: 'Text message to phone')));
    final labels = [for (final e in find.byKey(const ValueKey('ui-contact-label')).evaluate()) tester.getRect(find.byWidget(e.widget))];
    expect(labels[0].width, greaterThan(64));
    expect(labels.map((r) => r.width).toSet(), hasLength(1));
  });

  testWidgets('smsLabel and smsValue override the words; library strings otherwise', (tester) async {
    await pumpUi(tester, _card(_channels(label: 'Text', value: '+960 777 1234')));
    expect(find.text('Text'), findsOneWidget);
    expect(find.text('+960 777 1234'), findsNWidgets(2));
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(UiApp(
      config: const UiConfig(strings: UiStrings(contactSms: 'S', contactSmsValue: 'V', contactSmsSent: 'Done')),
      home: Align(alignment: Alignment.topLeft, child: _card(_channels(status: UiSendStatus.delivered))),
    ));
    await tester.pumpAndSettle();
    expect(find.text('S'), findsOneWidget);
    expect(find.text('V'), findsOneWidget);
    final handle = tester.ensureSemantics();
    expect(find.bySemanticsLabel('Done'), findsOneWidget);
    handle.dispose();
  });

  for (final layout in UiContactLayout.values) {
    group('$layout', () {
      testWidgets('sent / delivered: a tick named by its tick label; the email keeps its own Send', (tester) async {
        final handle = tester.ensureSemantics();
        for (final s in [UiSendStatus.sent, UiSendStatus.delivered]) {
          await pumpUi(tester, _card(_channels(layout: layout, status: s, tick: 'Texted 4 Nov, 19:03')));
          expect(find.byKey(const ValueKey('ui-contact-sms-sent')), findsOneWidget);
          expect(find.bySemanticsLabel('Texted 4 Nov, 19:03'), findsOneWidget);
          expect(find.byWidgetPredicate((w) => w is UiTooltip && w.message == 'Texted 4 Nov, 19:03'), findsOneWidget);
          expect(find.byKey(const ValueKey('ui-contact-sms-send')), findsNothing);
          expect(find.byKey(const ValueKey('ui-contact-sent')), findsNothing);
          expect(find.byKey(const ValueKey('ui-contact-send')), findsOneWidget);
        }
        await pumpUi(tester, _card(_channels(layout: layout, status: UiSendStatus.sent)));
        expect(find.bySemanticsLabel('Sent'), findsOneWidget);
        handle.dispose();
      });

      testWidgets('failed / bounced: Retry described by the error under the row; reports onSmsRetry', (tester) async {
        for (final s in [UiSendStatus.failed, UiSendStatus.bounced]) {
          final log = <String>[];
          await pumpUi(tester, _card(_channels(layout: layout, status: s, error: 'Number unreachable', log: log)));
          final retry = find.byKey(const ValueKey('ui-contact-sms-retry'));
          expect(tester.widget<UiButton>(retry).semanticHint, 'Number unreachable');
          expect(tester.widget<UiButton>(retry).label, 'Retry');
          final err = _rect(tester, 'ui-contact-sms-error');
          expect(find.text('Number unreachable'), findsOneWidget);
          expect(err.top, greaterThan(_rect(tester, 'ui-contact-sms-value').bottom));
          expect(find.byKey(const ValueKey('ui-contact-error')), findsNothing);
          await tester.tap(retry);
          expect(log, ['sms-retry'], reason: '$s');
        }
        await pumpUi(tester, _card(_channels(layout: layout, status: UiSendStatus.sent, error: 'Number unreachable')));
        expect(find.byKey(const ValueKey('ui-contact-sms-error')), findsNothing);
      });

      testWidgets('none / skipped: Send reports onSmsSend (not the email); a spinner while busy', (tester) async {
        for (final s in [UiSendStatus.none, UiSendStatus.skipped]) {
          final log = <String>[];
          await pumpUi(tester, _card(_channels(layout: layout, status: s, log: log)));
          final send = find.byKey(const ValueKey('ui-contact-sms-send'));
          expect(tester.widget<UiButton>(send).label, 'Send');
          await tester.tap(send);
          expect(log, ['sms-send'], reason: '$s');
        }
        // The spinner never settles: pump frames rather than pumpUi's pumpAndSettle.
        await tester.pumpWidget(UiApp(home: Align(alignment: Alignment.topLeft, child: _card(_channels(layout: layout, busy: true)))));
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.byKey(const ValueKey('ui-contact-sms-busy')), findsOneWidget);
        expect(find.byKey(const ValueKey('ui-contact-sms-send')), findsNothing);
        expect(find.byKey(const ValueKey('ui-contact-send')), findsOneWidget);
      });
    });
  }

  testWidgets('golden: the SMS row in each state, columns and compact, at phone width', (tester) async {
    await expectThemedGolden(tester, 'contact_channels_sms', height: 1500, (context) => _smsGallery(context));
  });

  testWidgets('compact: a line after the number, the value named "SMS, Text message", the state right after it', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, _card(_channels(layout: UiContactLayout.compact)));
    final values = [for (final e in find.byKey(const ValueKey('ui-contact-value')).evaluate()) tester.getRect(find.byWidget(e.widget))];
    final sms = _rect(tester, 'ui-contact-sms-value');
    expect(values, hasLength(2));
    expect(sms.top, greaterThan(values[1].bottom));
    expect(sms.left, values[0].left);
    expect(find.bySemanticsLabel('SMS, Text message'), findsOneWidget);
    final status = _rect(tester, 'ui-contact-sms-status');
    expect(status.left - sms.right, closeTo(8, 1));
    handle.dispose();
  });
}

/// Delivered, failed (with its error), not sent, sending: in columns, then in compact.
Widget _smsGallery(BuildContext context) {
  final t = context.ui;
  Widget card(Widget child) => Container(
        padding: EdgeInsets.all(t.space4),
        decoration: BoxDecoration(color: t.surface, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radiusLg)),
        child: child,
      );
  List<Widget> states(UiContactLayout layout) => [
        card(_channels(layout: layout, emailStatus: UiSendStatus.sent, status: UiSendStatus.delivered, tick: 'Texted 19:03')),
        card(_channels(layout: layout, emailStatus: UiSendStatus.sent, status: UiSendStatus.failed, error: "The number couldn't be reached.",
            messengers: const [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.telegram)])),
        card(_channels(layout: layout)),
        card(_channels(layout: layout, emailStatus: UiSendStatus.delivered, busy: true)),
      ];
  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
    ...states(UiContactLayout.columns),
    ...states(UiContactLayout.compact),
  ]);
}

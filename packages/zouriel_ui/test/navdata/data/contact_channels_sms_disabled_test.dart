import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../../helpers.dart';

// 0.115.0: a disabled SMS row with a reason (a number the app can't text). Twin of the Angular spec
// "ui-contact-channels disabled SMS row (0.115.0)".

const _apps = [
  UiMessengerChannel(app: UiMessengerApp.whatsapp, semanticLabel: 'Send to Sarah on WhatsApp'),
  UiMessengerChannel(app: UiMessengerApp.telegram),
];

const _reason = 'SMS: Maldives numbers only';

Widget _card(Widget child, {double width = 390}) => SizedBox(width: width, child: Padding(padding: const EdgeInsets.all(16), child: child));

UiContactChannels _channels({
  UiContactLayout layout = UiContactLayout.columns,
  UiSendStatus status = UiSendStatus.none,
  UiEmailStatus emailStatus = UiEmailStatus.none,
  bool busy = false,
  bool disabled = true,
  String? reason = _reason,
  String? value,
  List<String>? log,
}) =>
    UiContactChannels(
      layout: layout,
      email: 'sarah@example.com',
      emailStatus: emailStatus,
      phone: '+44 7700 900456',
      messengers: _apps,
      sms: true,
      smsStatus: status,
      smsError: 'Number unreachable',
      smsTickLabel: 'Texted 19:03',
      smsBusy: busy,
      smsValue: value,
      smsDisabled: disabled,
      smsDisabledReason: reason,
      onEmailSend: () => log?.add('email-send'),
      onSmsSend: () => log?.add('sms-send'),
      onSmsRetry: () => log?.add('sms-retry'),
    );

Rect _rect(WidgetTester tester, String key) => tester.getRect(find.byKey(ValueKey(key)));

const _controls = ['ui-contact-sms-send', 'ui-contact-sms-retry', 'ui-contact-sms-sent', 'ui-contact-sms-busy'];

void main() {
  for (final layout in UiContactLayout.values) {
    group('$layout', () {
      testWidgets('no Send, Retry, tick or spinner whatever the status (sent, busy too), no error; callbacks never fire', (tester) async {
        final log = <String>[];
        for (final s in UiSendStatus.values) {
          for (final busy in [false, true]) {
            // No spinner means the frame settles: pumpUi's pumpAndSettle would time out on one.
            await pumpUi(tester, _card(_channels(layout: layout, status: s, busy: busy, log: log)));
            for (final k in _controls) {
              expect(find.byKey(ValueKey(k)), findsNothing, reason: '$layout $s busy=$busy: $k');
            }
            expect(find.byType(UiSpinner), findsNothing);
            expect(find.byKey(const ValueKey('ui-contact-sms-error')), findsNothing);
            expect(find.text(_reason), findsOneWidget);
            // The status cell is still there (columns: it keeps the status column's width).
            expect(find.byKey(const ValueKey('ui-contact-sms-status')), findsOneWidget);
            // Taps anywhere on the row do nothing.
            await tester.tap(find.byKey(const ValueKey('ui-contact-sms-value')), warnIfMissed: false);
            await tester.tap(find.byKey(const ValueKey('ui-contact-sms-status')), warnIfMissed: false);
          }
        }
        expect(log, isEmpty);
        // The email row keeps its own Send.
        expect(find.byKey(const ValueKey('ui-contact-send')), findsOneWidget);
        final w = tester.widget<UiContactChannels>(find.byType(UiContactChannels));
        expect(w.onSmsSend, isNotNull, reason: 'the app passed callbacks; the row must still not call them');
      });

      testWidgets('the reason sits under the row where the error goes, muted; the value is muted too', (tester) async {
        await pumpUi(tester, _card(_channels(layout: layout)));
        final t = tester.element(find.byType(UiContactChannels)).ui;
        final reason = _rect(tester, 'ui-contact-sms-reason');
        final value = _rect(tester, 'ui-contact-sms-value');
        expect(reason.top, greaterThan(value.bottom));
        // Its text starts where the value's does (columns: the value column; compact: after the icon).
        expect(reason.left, value.left);
        final reasonText = tester.widget<Text>(find.byKey(const ValueKey('ui-contact-sms-reason')));
        expect(reasonText.style!.color, t.textMuted);
        expect(reasonText.style!.color, isNot(t.danger));
        expect(tester.widget<Text>(find.byKey(const ValueKey('ui-contact-sms-value'))).style!.color, t.textMuted);
        // The email's value keeps the normal text colour.
        expect(tester.widget<Text>(find.byKey(const ValueKey('ui-contact-value')).first).style!.color, t.text);
        // smsValue still shows.
        await pumpUi(tester, _card(_channels(layout: layout, value: '+44 7700 900456')));
        expect(find.text('+44 7700 900456'), findsNWidgets(2));
      });

      testWidgets('the row is one semantics node: named, enabled: false, the reason as its hint', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpUi(tester, _card(_channels(layout: layout)));
        final row = tester.getSemantics(find.byKey(const ValueKey('ui-contact-sms-row')));
        expect(row, containsSemantics(hint: _reason, hasEnabledState: true, isEnabled: false));
        // Named by the row's label, once (the web group's aria-label).
        expect(row.getSemanticsData().label, 'SMS');
        // The reason is read once, as the hint, not again as its own text.
        expect(find.bySemanticsLabel(_reason), findsNothing);
        // Without a reason: no line, no hint, still disabled.
        await pumpUi(tester, _card(_channels(layout: layout, reason: null)));
        expect(find.byKey(const ValueKey('ui-contact-sms-reason')), findsNothing);
        final node = tester.getSemantics(find.byKey(const ValueKey('ui-contact-sms-row')));
        expect(node, containsSemantics(hasEnabledState: true, isEnabled: false));
        expect(node.getSemanticsData().hint, '');
        handle.dispose();
      });

      testWidgets('nothing shifts: value and status line up with the email as an enabled row does', (tester) async {
        Future<(Rect, Rect, Rect, Rect)> measure(bool disabled) async {
          // The reference is an enabled row showing a tick (32 tall, as on the web); an enabled Send
          // keeps its 48 touch target in columns.
          await pumpUi(tester, _card(_channels(layout: layout, disabled: disabled, reason: null, status: UiSendStatus.sent)));
          return (
            _rect(tester, 'ui-contact-sms-value'),
            _rect(tester, 'ui-contact-sms-status'),
            tester.getRect(find.byKey(const ValueKey('ui-contact-value')).first),
            _rect(tester, 'ui-contact-status'),
          );
        }

        final on = await measure(false);
        final off = await measure(true);
        expect(off.$1.left, on.$1.left);
        expect(off.$1.left, off.$3.left);
        expect(off.$1.center.dy, closeTo(on.$1.center.dy, 0.001));
        if (layout == UiContactLayout.columns) {
          // The status cell keeps the 44 column, ending with the email's.
          expect(off.$2.right, off.$4.right);
          expect(off.$2.width, greaterThanOrEqualTo(UiContactChannels.statusMinWidth));
        }
      });
    });
  }

  testWidgets('default stays enabled: no smsDisabled means the 0.114 row (a reason alone changes nothing)', (tester) async {
    final log = <String>[];
    await pumpUi(
      tester,
      _card(UiContactChannels(phone: '+960 777 1234', sms: true, smsDisabledReason: 'ignored', onSmsSend: () => log.add('sms-send'))),
    );
    expect(find.byKey(const ValueKey('ui-contact-sms-row')), findsNothing);
    expect(find.text('ignored'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('ui-contact-sms-send')));
    expect(log, ['sms-send']);
    expect(const UiContactChannels().smsDisabled, isFalse);
  });

  testWidgets('golden: the disabled SMS row, columns and compact, at phone width', (tester) async {
    await expectThemedGolden(tester, 'contact_channels_sms_disabled', height: 720, (context) {
      final t = context.ui;
      Widget card(Widget child) => Container(
            padding: EdgeInsets.all(t.space4),
            decoration: BoxDecoration(color: t.surface, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radiusLg)),
            child: child,
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        card(_channels(emailStatus: UiSendStatus.sent)),
        card(_channels(emailStatus: UiSendStatus.sent, disabled: false, status: UiSendStatus.delivered)),
        card(_channels(layout: UiContactLayout.compact, emailStatus: UiSendStatus.sent)),
      ]);
    });
  });
}

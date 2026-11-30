import 'package:flutter/widgets.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';

// The 0.57 sections: messenger buttons (Buttons page), contact channels and table cell builders (Data
// page), phone input (Forms page). Kept in their own file so the pages' other sections stay untouched.

String _clock(DateTime d) => '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

/// Buttons page: "Messenger buttons".
class MessengerButtonSection extends StatefulWidget {
  const MessengerButtonSection({super.key});
  @override
  State<MessengerButtonSection> createState() => _MessengerButtonSectionState();
}

class _MessengerButtonSectionState extends State<MessengerButtonSection> {
  String _log = 'Nothing yet';
  final Map<UiMessengerApp, String> _opened = {};

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    void press(UiMessengerApp app) => setState(() {
          _opened[app] = 'Opened ${_clock(DateTime.now())}';
          _log = '${UiMessengerBrand.name(app)} pressed';
        });
    return DocSection(
      name: 'Messenger buttons',
      widget: 'UiMessengerButton',
      summary:
          'Opens a chat in WhatsApp, Viber or Telegram: the brand\'s fill, its official logo (unaltered, from each brand\'s own download) and the app\'s name in a dark ink that passes AA on the fill (white does not on any of the three), 44 high with the theme\'s corners. Logo and name are centred together. compact shows the logo alone (44x44; the name stays the accessible name); auto does so exactly when the whole name would not fit (never an ellipsis), for equal rows that must fit a phone. size sm draws a 28px box (logo 16, Telegram 20; a 12px badge) inside an invisible 44px hit area, for rows of small icons. ticked adds a success tick at the top-end corner, in the same place on every button; the button stays usable, tickLabel is read after the name and shown as a tooltip (long press on touch; a long press never presses the button). No app is hidden on any platform. It only reports the press: the app opens the link. The web twin is ui-messenger-button.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space4, children: [
        Wrap(spacing: t.space2, runSpacing: t.space3, children: [
          for (final app in UiMessengerApp.values) UiMessengerButton(app: app, ticked: _opened.containsKey(app), tickLabel: _opened[app], onPressed: () => press(app)),
        ]),
        Wrap(spacing: t.space3, runSpacing: t.space3, children: [
          for (final app in UiMessengerApp.values) UiMessengerButton(app: app, compact: UiMessengerCompact.on, onPressed: () => press(app)),
          UiMessengerButton(app: UiMessengerApp.viber, compact: UiMessengerCompact.on, ticked: true, tickLabel: 'Opened yesterday', onPressed: () => press(UiMessengerApp.viber)),
          const UiMessengerButton(app: UiMessengerApp.telegram, onPressed: null),
        ]),
        Row(spacing: t.space2, children: [
          for (final app in UiMessengerApp.values)
            Expanded(child: UiMessengerButton(app: app, expand: true, compact: UiMessengerCompact.auto, ticked: _opened.containsKey(app), tickLabel: _opened[app], onPressed: () => press(app))),
        ]),
        UiText('size: sm (28px boxes with 44px hit areas)', variant: UiTextVariant.caption),
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (final app in UiMessengerApp.values)
            UiMessengerButton(app: app, size: UiMessengerSize.sm, compact: UiMessengerCompact.on, ticked: _opened.containsKey(app), tickLabel: _opened[app], onPressed: () => press(app)),
        ]),
        Wrap(spacing: t.space2, runSpacing: t.space2, children: [
          for (final app in UiMessengerApp.values) UiMessengerButton(app: app, size: UiMessengerSize.sm, onPressed: () => press(app)),
        ]),
        UiText(_log, variant: UiTextVariant.caption),
      ]),
      code: '''Row(spacing: 8, children: [
  for (final app in UiMessengerApp.values)
    Expanded(
      child: UiMessengerButton(
        app: app,
        expand: true,
        compact: UiMessengerCompact.auto,
        ticked: opened.containsKey(app),
        tickLabel: opened[app],
        onPressed: () => openChat(app),
      ),
    ),
])''',
      api: const [
        ApiRow('app', 'UiMessengerApp', 'whatsapp, viber or telegram.'),
        ApiRow('onPressed', 'VoidCallback?', 'Open the chat. Null disables the button (half opacity).'),
        ApiRow('label', 'String?', 'The visible words.', def: 'the app\'s name'),
        ApiRow('size', 'UiMessengerSize', 'md (44) or sm (a 28px box, 13px words, a 12px badge, inside an invisible 44px hit area).', def: 'md'),
        ApiRow('compact', 'UiMessengerCompact', 'off, on (logo only, 44x44), auto (logo only when the whole label would not fit; never an ellipsis).', def: 'off'),
        ApiRow('expand', 'bool', 'Fill the width; logo and words stay centred.', def: 'false'),
        ApiRow('ticked', 'bool', 'The success tick badge at the top-end corner. Still usable.', def: 'false'),
        ApiRow('tickLabel', 'String?', 'What the tick means: read after the name, shown as a tooltip.', def: 'UiStrings.messengerOpened'),
        ApiRow('semanticLabel', 'String?', 'The accessible name ("Send to Aisha on WhatsApp").', def: 'label'),
        ApiRow('focusNode / autofocus', 'FocusNode? / bool', 'Keyboard focus.'),
      ],
      shapes: 'enum UiMessengerApp { whatsapp, viber, telegram }\nenum UiMessengerSize { sm, md }\nenum UiMessengerCompact { off, on, auto }\n// Brand colours, logo sizes and the fill: UiMessengerBrand.\n// labelledWidth(context): the width auto needs to show the label.',
    );
  }
}

/// Data page: "Contact channels".
class ContactChannelsSection extends StatefulWidget {
  const ContactChannelsSection({super.key});
  @override
  State<ContactChannelsSection> createState() => _ContactChannelsSectionState();
}

class _ContactChannelsSectionState extends State<ContactChannelsSection> {
  final Map<UiMessengerApp, String> _ticks = {};
  bool _busy = false;
  UiEmailStatus _second = UiEmailStatus.bounced;

  Future<void> _retry() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _busy = false;
        _second = UiEmailStatus.sent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    Widget card(Widget child) => UiCard(child: child);
    return DocSection(
      name: 'Contact channels',
      widget: 'UiContactChannels',
      summary:
          'One person\'s ways to be reached, in columns that line up: Email (label, address, status), Number, and under it a row of messenger buttons that starts at the value column. The label column is at least 64 wide (as wide as the widest label), the status column at least 44. The email status is a Send button, a success tick (sent or delivered, emailTickLabel as its tooltip and name), Retry with the error under the row (failed or bounced), or a spinner while emailBusy. The buttons are small icons (size sm: 28px boxes 8 apart, with 44px hit areas that split their overlap) starting at the value column, keeping their full names for screen readers. It only reports presses: the app sends and sets the ticks. Press a button below to tick it. The web twin is ui-contact-channels.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiText('layout: compact, in a phone-width card', variant: UiTextVariant.caption),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 358),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
              UiCard(
                child: UiContactChannels(
                  layout: UiContactLayout.compact,
                  email: 'aisha@example.com',
                  emailStatus: UiEmailStatus.delivered,
                  emailTickLabel: 'Emailed 4 Nov, 19:02',
                  phone: '+960 777 1234',
                  messengers: [
                    for (final app in UiMessengerApp.values)
                      UiMessengerChannel(app: app, ticked: _ticks.containsKey(app), tickLabel: _ticks[app], semanticLabel: 'Send to Aisha on ${UiMessengerBrand.name(app)}'),
                  ],
                  onMessengerPressed: (app) => setState(() => _ticks[app] = 'Opened ${_clock(DateTime.now())}'),
                ),
              ),
              UiCard(
                child: UiContactChannels(
                  layout: UiContactLayout.compact,
                  email: 'hassan@exampel.com',
                  emailStatus: _second,
                  emailBusy: _busy,
                  emailError: 'The address bounced: no such mailbox.',
                  phone: '+44 7700 900123',
                  messengers: const [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.telegram)],
                  onEmailRetry: _retry,
                  onMessengerPressed: (_) {},
                ),
              ),
            ]),
          ),
        ),
        UiText('layout: columns (the default)', variant: UiTextVariant.caption),
        card(UiContactChannels(
          email: 'aisha@example.com',
          emailStatus: UiEmailStatus.delivered,
          emailTickLabel: 'Emailed 4 Nov, 19:02',
          phone: '+960 777 1234',
          messengers: [
            for (final app in UiMessengerApp.values)
              UiMessengerChannel(app: app, ticked: _ticks.containsKey(app), tickLabel: _ticks[app], semanticLabel: 'Send to Aisha on ${UiMessengerBrand.name(app)}'),
          ],
          onMessengerPressed: (app) => setState(() => _ticks[app] = 'Opened ${_clock(DateTime.now())}'),
        )),
        card(UiContactChannels(
          email: 'hassan@exampel.com',
          emailStatus: _second,
          emailBusy: _busy,
          emailError: 'The address bounced: no such mailbox.',
          phone: '+44 7700 900123',
          messengers: const [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.viber, hidden: true), UiMessengerChannel(app: UiMessengerApp.telegram)],
          onEmailRetry: _retry,
          onMessengerPressed: (_) {},
        )),
      ]),
      code: '''UiContactChannels(
  email: guest.email,
  emailStatus: UiEmailStatus.delivered,
  emailTickLabel: 'Emailed 4 Nov, 19:02',
  phone: guest.phone,
  messengers: [
    for (final app in UiMessengerApp.values)
      UiMessengerChannel(app: app, ticked: guest.opened(app), tickLabel: guest.openedLabel(app)),
  ],
  onEmailSend: sendEmail,
  onEmailRetry: sendEmail,
  onMessengerPressed: openChat,
)''',
      api: const [
        ApiRow('email', 'String?', 'The address; no row without one.'),
        ApiRow('emailStatus', 'UiEmailStatus', 'none / skipped: Send; sent / delivered: tick; failed / bounced: Retry.', def: 'none'),
        ApiRow('emailTickLabel', 'String?', 'The tick\'s tooltip and name.', def: 'UiStrings.contactEmailSent'),
        ApiRow('emailError', 'String?', 'Shown under the row with Retry; describes the Retry button.'),
        ApiRow('emailBusy', 'bool', 'A spinner in the status cell.', def: 'false'),
        ApiRow('phone', 'String?', 'Shown as given; no number or messenger row without one.'),
        ApiRow('messengers', 'List<UiMessengerChannel>', 'The buttons under the number, in order.', def: '[]'),
        ApiRow('emailLabel / numberLabel', 'String?', 'Row labels.', def: 'UiStrings.contactEmail / contactNumber'),
        ApiRow('layout', 'UiContactLayout', 'columns (label | value | status) or compact: one line per contact for phone cards, a small icon, the value, its state right after it, the buttons at the end of the number line (under it when they don\'t fit).', def: 'columns'),
        ApiRow('sms', 'bool', 'Show the SMS row (0.114.0), only with a phone: under the messenger buttons in columns, a line after the number in compact. See "Contact channels: SMS".', def: 'false'),
        ApiRow('smsStatus', 'UiSendStatus', 'As emailStatus: none / skipped: Send; sent / delivered: tick; failed / bounced: Retry.', def: 'none'),
        ApiRow('smsTickLabel', 'String?', 'The SMS tick\'s tooltip and name.', def: 'UiStrings.contactSmsSent'),
        ApiRow('smsError', 'String?', 'Shown under the SMS row with Retry; describes its Retry button.'),
        ApiRow('smsBusy', 'bool', 'A spinner in the SMS status cell.', def: 'false'),
        ApiRow('smsLabel / smsValue', 'String?', 'The SMS row label and value text (the number itself is on the Number row).', def: 'UiStrings.contactSms / contactSmsValue'),
        ApiRow('smsDisabled', 'bool', 'The SMS row stays visible but unusable (0.115.0): no Send, Retry, tick or spinner whatever smsStatus is, the value muted, semantics enabled: false; onSmsSend / onSmsRetry are never called. Same columns, so nothing shifts.', def: 'false'),
        ApiRow('smsDisabledReason', 'String?', 'Why it is disabled ("SMS: Maldives numbers only"): a muted line under the row, where the error goes, and the row\'s semantic hint.'),
      ],
      callbacks: const [
        ApiRow('onEmailSend', 'VoidCallback?', 'Send pressed.'),
        ApiRow('onEmailRetry', 'VoidCallback?', 'Retry pressed.'),
        ApiRow('onSmsSend', 'VoidCallback?', 'SMS Send pressed (never while smsDisabled).'),
        ApiRow('onSmsRetry', 'VoidCallback?', 'SMS Retry pressed (never while smsDisabled).'),
        ApiRow('onMessengerPressed', 'ValueChanged<UiMessengerApp>?', 'A messenger button pressed.'),
      ],
      shapes: 'enum UiContactLayout { columns, compact }\nenum UiSendStatus { none, skipped, sent, delivered, failed, bounced }\ntypedef UiEmailStatus = UiSendStatus; // its older name\nclass UiMessengerChannel { UiMessengerApp app; bool ticked; String? tickLabel; String? semanticLabel; bool hidden; }',
    );
  }
}

/// Data page: "Contact channels: SMS" (0.114.0), the SMS row in each state, in both layouts.
class ContactChannelsSmsSection extends StatefulWidget {
  const ContactChannelsSmsSection({super.key});
  @override
  State<ContactChannelsSmsSection> createState() => _ContactChannelsSmsSectionState();
}

class _ContactChannelsSmsSectionState extends State<ContactChannelsSmsSection> {
  bool _busy = false;
  UiSendStatus _hassan = UiSendStatus.failed;
  // Ibrahim: Send spins for 2 s, then ticks (a demo that spins forever would never let the page settle).
  bool _texting = false;
  UiSendStatus _ibrahim = UiSendStatus.none;

  Future<void> _text() async {
    setState(() => _texting = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _texting = false;
        _ibrahim = UiSendStatus.sent;
      });
    }
  }

  Future<void> _retry() async {
    setState(() => _busy = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) {
      setState(() {
        _busy = false;
        _hassan = UiSendStatus.sent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    const apps = [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.viber), UiMessengerChannel(app: UiMessengerApp.telegram)];
    // One guest per state: delivered, failed (Retry works), not sent (Send), and Ibrahim, whose Send shows the spinner.
    List<UiContactChannels> guests(UiContactLayout layout) => [
          UiContactChannels(
            layout: layout,
            email: 'aisha@example.com',
            emailStatus: UiSendStatus.sent,
            emailTickLabel: 'Emailed 4 Nov, 19:02',
            phone: '+960 777 1234',
            messengers: apps,
            sms: true,
            smsStatus: UiSendStatus.delivered,
            smsTickLabel: 'Texted 4 Nov, 19:03',
            onMessengerPressed: (_) {},
          ),
          UiContactChannels(
            layout: layout,
            email: 'hassan@example.com',
            emailStatus: UiSendStatus.sent,
            emailTickLabel: 'Emailed 4 Nov, 19:02',
            phone: '+44 7700 900123',
            messengers: const [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.telegram)],
            sms: true,
            smsStatus: _hassan,
            smsBusy: _busy,
            smsError: 'The number couldn\'t be reached.',
            smsTickLabel: 'Texted just now',
            onSmsRetry: _retry,
            onMessengerPressed: (_) {},
          ),
          UiContactChannels(
            layout: layout,
            email: 'mariyam@example.com',
            phone: '+960 999 4321',
            messengers: apps,
            sms: true,
            onEmailSend: () {},
            onSmsSend: () {},
            onMessengerPressed: (_) {},
          ),
          UiContactChannels(
            layout: layout,
            email: 'ibrahim@example.com',
            emailStatus: UiSendStatus.delivered,
            phone: '+960 788 0011',
            messengers: apps,
            sms: true,
            smsStatus: _ibrahim,
            smsBusy: _texting,
            smsTickLabel: 'Texted just now',
            onSmsSend: _text,
            onMessengerPressed: (_) {},
          ),
          // Sarah (0.115.0): a UK number the app can't text, so the row is disabled with the reason.
          UiContactChannels(
            layout: layout,
            email: 'sarah@example.com',
            emailStatus: UiSendStatus.sent,
            emailTickLabel: 'Emailed 4 Nov, 19:02',
            phone: '+44 7700 900456',
            messengers: const [UiMessengerChannel(app: UiMessengerApp.whatsapp), UiMessengerChannel(app: UiMessengerApp.telegram)],
            sms: true,
            smsDisabled: true,
            smsDisabledReason: 'SMS: Maldives numbers only',
            onSmsSend: () {},
            onMessengerPressed: (_) {},
          ),
        ];
    return DocSection(
      name: 'Contact channels: SMS',
      widget: 'UiContactChannels',
      summary:
          'With sms: true (0.114.0) and a phone, an SMS row for a text the server sends, like the email: label "SMS", value "Text message" (smsLabel, smsValue; the number itself is on the Number row). In columns it sits under the messenger buttons, 8 below them, on the same label | value | status columns, so its status lines up with the email\'s; in compact it is one more line after the number\'s, with a message icon. Its status works exactly like the email\'s: a tick when sent or delivered (smsTickLabel its tooltip and name), Retry with smsError under the row when it failed or bounced, Send otherwise, a spinner while smsBusy; presses go to onSmsSend and onSmsRetry. Off by default. Retry on Hassan, or Send on Ibrahim, shows the spinner for two seconds and then the tick. smsDisabled (0.115.0, Sarah) keeps the row on screen but unusable, for a number the app can\'t text: no Send, Retry, tick or spinner, the value muted, semantics enabled: false, and smsDisabledReason as a muted line under the row (in the error\'s place) that is its hint; the row keeps its columns.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiText('layout: columns', variant: UiTextVariant.caption),
        for (final g in guests(UiContactLayout.columns)) UiCard(child: g),
        UiText('layout: compact, in a phone-width card', variant: UiTextVariant.caption),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 358),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
              for (final g in guests(UiContactLayout.compact)) UiCard(child: g),
            ]),
          ),
        ),
      ]),
      code: '''UiContactChannels(
  email: guest.email,
  emailStatus: guest.emailStatus,
  phone: guest.phone,
  messengers: channels,
  sms: true,
  smsStatus: guest.smsStatus,         // UiSendStatus
  smsTickLabel: guest.textedAt,       // 'Texted 4 Nov, 19:03'
  smsError: guest.smsError,
  smsBusy: texting,
  onSmsSend: text,
  onSmsRetry: text,
  // A number the app can't text (0.115.0):
  smsDisabled: !guest.canText,
  smsDisabledReason: 'SMS: Maldives numbers only',
)''',
    );
  }
}

typedef _Guest = ({String name, String status, bool opened});

/// Data page: a table with a custom cell.
class TableCellSection extends StatefulWidget {
  const TableCellSection({super.key});
  @override
  State<TableCellSection> createState() => _TableCellSectionState();
}

class _TableCellSectionState extends State<TableCellSection> {
  final List<_Guest> _guests = [
    (name: 'Aisha Mohamed', status: 'Coming', opened: true),
    (name: 'Hassan Ali', status: 'Not replied', opened: false),
    (name: 'Mariyam Zahir', status: 'Declined', opened: true),
  ];
  String _last = 'Nothing yet';

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    UiStatus tone(String s) => switch (s) { 'Coming' => UiStatus.success, 'Declined' => UiStatus.danger, _ => UiStatus.neutral };
    return DocSection(
      name: 'Table: custom cells',
      widget: 'UiColumn.cellBuilder',
      summary:
          'A column\'s cellBuilder draws its cells as widgets (a status pill, a button) in place of the formatted text, inside the usual cell padding and alignment. Sorting still uses the column\'s value. The web twin is the uiCell template inside ui-table.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
        UiTable<_Guest>(
          columns: [
            UiColumn(key: 'name', header: 'Guest', sortable: true, value: (g) => g.name),
            UiColumn(key: 'status', header: 'Reply', sortable: true, value: (g) => g.status, cellBuilder: (context, g) => UiBadge(label: g.status, tone: tone(g.status))),
            UiColumn(
              key: 'whatsapp',
              header: 'WhatsApp',
              cellBuilder: (context, g) => UiMessengerButton(
                app: UiMessengerApp.whatsapp,
                compact: UiMessengerCompact.on,
                ticked: g.opened,
                semanticLabel: 'Send to ${g.name} on WhatsApp',
                onPressed: () => setState(() => _last = 'WhatsApp for ${g.name}'),
              ),
            ),
          ],
          data: _guests,
        ),
        UiText(_last, variant: UiTextVariant.caption),
      ]),
      code: '''UiColumn<Guest>(
  key: 'status',
  header: 'Reply',
  sortable: true,
  value: (g) => g.status,
  cellBuilder: (context, g) => UiBadge(label: g.status, tone: toneOf(g.status)),
)''',
      api: const [
        ApiRow('cellBuilder', 'Widget Function(BuildContext, T row)?', 'Builds the cell in place of format\'s text; sort still reads value.'),
      ],
    );
  }
}

/// Forms page: "Phone input".
class PhoneInputSection extends StatefulWidget {
  const PhoneInputSection({super.key});
  @override
  State<PhoneInputSection> createState() => _PhoneInputSectionState();
}

class _PhoneInputSectionState extends State<PhoneInputSection> {
  final _form = GlobalKey<FormState>();
  String? _phone;
  String _country = 'GB';
  String _saved = '';

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Phone input',
      widget: 'UiPhoneInput',
      summary:
          'A phone number as one E.164 string (+447700900123): a country button (flag and dial code) opening a searchable list of every country (by name, ISO code or dial code), beside the number field. A value picks its country from its dial code (for a shared code like +1, by the number\'s leading digits, else defaultCountry, else the main country) and the field shows the national digits as stored. Out: the typed digits with spaces, dashes, dots and brackets dropped and the trunk prefix removed (the UK\'s leading 0; Italy keeps its 0). Typing or pasting +44… or 0044… switches the country. Empty, or no country chosen: null. Without defaultCountry no country is assumed (a globe and +). Checking that a number is real is the app\'s job; show the result with invalid or a form field error. The web twin is ui-phone-input.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiFormField(
          label: 'Mobile',
          hint: 'Country: $_country',
          child: UiPhoneInput(
            value: _phone,
            defaultCountry: 'GB',
            placeholder: '7700 900123',
            onChanged: (v) => setState(() => _phone = v),
            onCountryChanged: (iso) => setState(() => _country = iso),
          ),
        ),
        UiText('Value: ${_phone ?? 'null'}', variant: UiTextVariant.caption),
        Form(
          key: _form,
          child: UiFormField<String>.validated(
            label: 'Emergency contact (no default country)',
            required: true,
            validator: (v) => v != null && v.length < 8 ? 'That number looks too short' : null,
            builder: (field) => UiPhoneInput(value: field.value, onChanged: field.didChange),
          ),
        ),
        Row(spacing: t.space3, children: [
          UiButton(
            label: 'Save',
            size: UiSize.sm,
            onPressed: () => setState(() => _saved = _form.currentState!.validate() ? 'Saved' : 'Fix the errors'),
          ),
          UiText(_saved, variant: UiTextVariant.caption),
        ]),
      ]),
      code: '''UiFormField(
  label: 'Mobile',
  child: UiPhoneInput(
    value: phone,                  // '+447700900123' or null
    defaultCountry: 'GB',
    onChanged: (v) => setState(() => phone = v),
  ),
)''',
      api: const [
        ApiRow('value / onChanged', 'String? / ValueChanged<String?>', 'E.164, or null when empty or no country is chosen.'),
        ApiRow('defaultCountry', 'String?', 'ISO 3166 alpha-2 chosen while the value is empty. No default otherwise.'),
        ApiRow('onCountryChanged', 'ValueChanged<String>?', 'The ISO code the user picked (from the list or by typing +).'),
        ApiRow('placeholder', 'String?', 'For the number field.'),
        ApiRow('semanticLabel', 'String?', 'The number field\'s name.', def: 'the form field label, else "Phone number"'),
        ApiRow('size', 'UiSize', 'sm, md, lg as other fields.', def: 'md'),
        ApiRow('invalid', 'bool', 'Red border (also set by a UiFormField error).', def: 'false'),
        ApiRow('radius', 'bool?', 'Rounded corners; defaults to UiConfig.radius.'),
        ApiRow('enabled', 'bool', 'False greys it out.', def: 'true'),
        ApiRow('focusNode / autofocus', 'FocusNode? / bool', 'The number field\'s focus.'),
      ],
      callbacks: const [
        ApiRow('uiPhoneSplit / uiPhoneE164 / uiPhoneSearch', 'functions', 'The same parsing, output and search the widget uses; uiPhoneCountries holds the 245 countries (libphonenumber v9.0.42).'),
      ],
      shapes: 'class UiPhoneCountry { String iso2, name, dial, trunk, leading; bool main; String flag; }',
    );
  }
}

/// Buttons page: "Messenger switch".
class MessengerSwitchSection extends StatefulWidget {
  const MessengerSwitchSection({super.key});
  @override
  State<MessengerSwitchSection> createState() => _MessengerSwitchSectionState();
}

class _MessengerSwitchSectionState extends State<MessengerSwitchSection> {
  UiMessengerApp _app = UiMessengerApp.whatsapp;
  int _sent = 0;
  String _last = 'Nothing sent yet';

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Messenger switch',
      widget: 'UiMessengerSwitch',
      summary:
          'A "Send next on WhatsApp" button that is also a channel switch: the pill (the brand\'s fill and logo, the words and an optional second line) sends with the current app; the chevrons, a swipe across the pill (finger left = next, right = previous, mirrored in RTL), the arrow keys (Home/End for first/last) and the logo dots under it change the channel. Centred, up to 360 wide; the words wrap to two lines on a narrow screen. disabled only stops sending: the channel can still change. Controlled: give the new value back from onChanged. The web twin is ui-messenger-switch.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiMessengerSwitch(
          value: _app,
          sublabel: 'Next: Aisha',
          onChanged: (a) => setState(() => _app = a),
          onPressed: (a) => setState(() {
            _sent++;
            _last = 'Sent $_sent: ${UiMessengerBrand.name(a)}';
          }),
        ),
        Center(child: UiText(_last, variant: UiTextVariant.caption)),
      ]),
      code: '''UiMessengerSwitch(
  value: channel,
  sublabel: 'Next: \${next.name}',
  onChanged: (app) => setState(() => channel = app),
  onPressed: (app) => sendNext(app),
)''',
      api: const [
        ApiRow('value / onChanged', 'UiMessengerApp / ValueChanged<UiMessengerApp>?', 'The channel; give the new one back.'),
        ApiRow('apps', 'List<UiMessengerApp>', 'The channels, in order; chevrons and swipes wrap round.', def: 'all three'),
        ApiRow('label', 'String?', 'The pill\'s words (up to two lines).', def: 'UiStrings.messengerSendNext ("Send next on {app}")'),
        ApiRow('sublabel', 'String?', 'A second line, e.g. "Next: Aisha".'),
        ApiRow('disabled', 'bool', 'The pill doesn\'t send (half opacity); switching still works.', def: 'false'),
        ApiRow('focusNode', 'FocusNode?', 'The pill\'s focus.'),
      ],
      callbacks: const [
        ApiRow('onPressed', 'ValueChanged<UiMessengerApp>?', 'The pill was tapped (or Enter/Space): the current app. Never fired by a swipe.'),
      ],
    );
  }
}

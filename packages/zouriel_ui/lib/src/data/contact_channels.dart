import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../button/button.dart';
import '../button/messenger_button.dart';
import '../core/icon.dart';
import '../core/types.dart';
import '../feedback/spinner.dart';
import '../overlay/tooltip.dart';
import '../theme/theme.dart';

/// Where a message the server sends the contact (the email, the SMS) stands (the web
/// `UiSendStatus`: `'none' | 'skipped' | 'sent' | 'delivered' | 'failed' | 'bounced'`).
/// sent / delivered: a tick; failed / bounced: Retry; none / skipped: Send.
enum UiSendStatus { none, skipped, sent, delivered, failed, bounced }

/// Where an email to the contact stands: [UiSendStatus] under its older name.
typedef UiEmailStatus = UiSendStatus;

/// One message the server sends (the email or the SMS): what its status cell shows and reports.
class _Send {
  const _Send({
    required this.prefix,
    required this.status,
    required this.tickLabel,
    required this.sentName,
    required this.error,
    required this.busy,
    required this.onSend,
    required this.onRetry,
    this.disabled = false,
    this.reason,
  });

  /// The keys' prefix: 'ui-contact' for the email (the keys it has always had), 'ui-contact-sms'.
  final String prefix;
  final UiSendStatus status;
  final String? tickLabel;
  final String sentName;
  final String? error;
  final bool busy;
  final VoidCallback? onSend;
  final VoidCallback? onRetry;

  /// Shown but unusable (0.115.0): no status control, a muted value, the [reason] under the row.
  final bool disabled;
  final String? reason;

  /// The reason shown under a disabled row.
  String get shownReason => disabled ? (reason ?? '') : '';

  bool get failed => status == UiSendStatus.failed || status == UiSendStatus.bounced;

  /// The error shown under the row: only when it failed (never while disabled).
  String get shownError => !disabled && failed ? (error ?? '') : '';

  ValueKey<String> key(String part) => ValueKey('$prefix-$part');
}

/// How a [UiContactChannels] is laid out (the web `layout: 'columns' | 'compact'`).
enum UiContactLayout {
  /// Label | value | status columns shared by every row (the 0.57 look).
  columns,

  /// One line per contact for phone cards: a small icon, the value, its state right after it; the
  /// messenger buttons at the end of the number line (or on the next line when they don't fit).
  compact,
}

/// One messenger button in a [UiContactChannels] (the web `UiMessengerChannel`).
@immutable
class UiMessengerChannel {
  const UiMessengerChannel({required this.app, this.ticked = false, this.tickLabel, this.semanticLabel, this.hidden = false});

  final UiMessengerApp app;

  /// Show the tick badge (e.g. the chat was already opened).
  final bool ticked;
  final String? tickLabel;

  /// The button's accessible name (the web `ariaLabel`).
  final String? semanticLabel;

  /// Leave this button out.
  final bool hidden;
}

/// `ui-contact-channels`: how to reach one person, as rows that share three columns
/// (label | value | status): the email address with its status (a Send button, a sent tick, a
/// Retry button with the error under it, or a spinner while [emailBusy]); the phone number; and
/// under it, starting at the value column, a small icon-only messenger button per channel
/// (`UiMessengerSize.sm`, 28px boxes 8 apart, each with a 44px hit area), left-aligned. The buttons
/// keep their full names for screen readers.
///
/// The email row shows only with a non-empty [email], the number and messenger rows only with a
/// non-empty [phone] (shown as given).
///
/// With [sms] (0.114.0) and a phone, an SMS row (label "SMS", value "Text message") sits under the
/// messenger buttons on the same three columns, so its status lines up with the email's; it works
/// like the email's status ([smsStatus], [smsTickLabel], [smsError], [smsBusy], [onSmsSend],
/// [onSmsRetry]). In compact it is one more line after the number's, with a message icon.
/// [smsDisabled] (0.115.0) keeps the SMS row on screen but unusable: no status control, a muted
/// value, and [smsDisabledReason] as a muted line under it (in the error's place) that is the row's
/// semantic hint.
/// Twin of Angular's `ui-contact-channels`.
class UiContactChannels extends StatelessWidget {
  const UiContactChannels({
    super.key,
    this.email,
    this.emailStatus = UiEmailStatus.none,
    this.emailTickLabel,
    this.emailError,
    this.emailBusy = false,
    this.phone,
    this.messengers = const [],
    this.emailLabel,
    this.numberLabel,
    this.onEmailSend,
    this.onEmailRetry,
    this.onMessengerPressed,
    this.layout = UiContactLayout.columns,
    this.sms = false,
    this.smsStatus = UiSendStatus.none,
    this.smsTickLabel,
    this.smsError,
    this.smsBusy = false,
    this.smsLabel,
    this.smsValue,
    this.onSmsSend,
    this.onSmsRetry,
    this.smsDisabled = false,
    this.smsDisabledReason,
  });

  /// The SMS row stays visible but can't be used (0.115.0), e.g. a number the app can't text: no
  /// Send, Retry, tick or spinner whatever [smsStatus] is, the value in the muted text colour, the
  /// row's semantics `enabled: false`, and [onSmsSend] / [onSmsRetry] are never called. Default false.
  final bool smsDisabled;

  /// Why the SMS row is disabled ("SMS: Maldives numbers only"): a muted line under the row, where
  /// the error goes, and the row's semantic hint (its description).
  final String? smsDisabledReason;

  /// Show the SMS row (0.114.0): the server texts the person, like the email. Only with a [phone];
  /// off by default, so existing uses are unchanged.
  final bool sms;
  final UiSendStatus smsStatus;

  /// What the SMS tick means ("Texted 4 Nov, 19:03"): its tooltip and name; default
  /// [UiStrings.contactSmsSent].
  final String? smsTickLabel;

  /// Shown under the SMS row when it failed or bounced (and describes its Retry button).
  final String? smsError;

  /// A spinner in the SMS status while the text is on its way.
  final bool smsBusy;

  /// The SMS row's label; default [UiStrings.contactSms].
  final String? smsLabel;

  /// The SMS row's value text; default [UiStrings.contactSmsValue] (the number is on the Number row).
  final String? smsValue;
  final VoidCallback? onSmsSend;
  final VoidCallback? onSmsRetry;

  /// [UiContactLayout.columns] (default) or [UiContactLayout.compact].
  final UiContactLayout layout;

  final String? email;
  final UiEmailStatus emailStatus;

  /// The sent tick's tooltip and name ("Sent 14:05"); default [UiStrings.contactEmailSent].
  final String? emailTickLabel;

  /// Shown under the email row when it failed or bounced (and describes the Retry button).
  final String? emailError;

  /// A spinner in place of the status while an email is on its way.
  final bool emailBusy;
  final String? phone;
  final List<UiMessengerChannel> messengers;

  /// The email row's label; default [UiStrings.contactEmail].
  final String? emailLabel;

  /// The number row's label; default [UiStrings.contactNumber].
  final String? numberLabel;
  final VoidCallback? onEmailSend;
  final VoidCallback? onEmailRetry;
  final ValueChanged<UiMessengerApp>? onMessengerPressed;

  /// The label column's minimum width.
  static const double labelMinWidth = 64;

  /// The status column's minimum width.
  static const double statusMinWidth = 44;

  /// A row's minimum height.
  static const double rowMinHeight = 32;

  /// The gap between the messenger buttons' painted boxes.
  static const double messengerGap = 8;

  /// The room above the messenger boxes for their tick badges.
  static const double messengerBadgeRoom = 4;

  @override
  Widget build(BuildContext context) {
    if (layout == UiContactLayout.compact) return _compact(context);
    final t = context.ui;
    final s = context.uiStrings;
    final hasEmail = (email ?? '').isNotEmpty;
    final hasPhone = (phone ?? '').isNotEmpty;
    final visible = hasPhone ? [for (final m in messengers) if (!m.hidden) m] : const <UiMessengerChannel>[];
    final emailText = emailLabel ?? s.contactEmail;
    final numberText = numberLabel ?? s.contactNumber;
    final labelStyle = context.uiText.body.copyWith(fontSize: t.fontSizeSm, fontWeight: FontWeight.w600, height: 20 / t.fontSizeSm, color: t.textMuted);
    final valueStyle = context.uiText.body.copyWith(fontSize: t.fontSizeMd, height: 20 / t.fontSizeMd, color: t.text);

    // The label column: as wide as the widest label shown, at least 64.
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    double measure(String text) {
      final p = TextPainter(text: TextSpan(text: text, style: labelStyle), textDirection: direction, textScaler: scaler, maxLines: 1)..layout();
      final w = p.width;
      p.dispose();
      return w;
    }

    final showSms = sms && hasPhone;
    final smsText = smsLabel ?? s.contactSms;
    var labelWidth = labelMinWidth;
    if (hasEmail) labelWidth = math.max(labelWidth, measure(emailText).ceilToDouble());
    if (hasPhone) labelWidth = math.max(labelWidth, measure(numberText).ceilToDouble());
    if (showSms) labelWidth = math.max(labelWidth, measure(smsText).ceilToDouble());
    final valueStart = labelWidth + t.space3;

    Widget label(String text) => SizedBox(
          key: const ValueKey('ui-contact-label'),
          width: labelWidth,
          child: Text(text, style: labelStyle, maxLines: 1, overflow: TextOverflow.ellipsis),
        );
    Widget value(String text, {Key key = const ValueKey('ui-contact-value'), bool muted = false}) => UiTooltip(
          message: text,
          child: Text(text, key: key, style: muted ? valueStyle.copyWith(color: t.textMuted) : valueStyle, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false),
        );
    Widget row(List<Widget> children) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: rowMinHeight),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, spacing: t.space3, children: children),
        );
    // A row for a message the server sends: label | value | status, the error under it.
    Widget sendRow(String labelText, Widget valueWidget, _Send c) {
      final error = c.shownError;
      final reason = c.shownReason;
      return _disabledSemantics(c, Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
        row([
          label(labelText),
          Expanded(child: valueWidget),
          // Disabled: the cell stays (the status column keeps its width), empty.
          ConstrainedBox(
            key: c.key('status'),
            constraints: const BoxConstraints(minWidth: statusMinWidth),
            child: c.disabled ? const SizedBox.shrink() : Align(alignment: AlignmentDirectional.centerEnd, widthFactor: 1, child: _status(context, c)),
          ),
        ]),
        // 4px under the row (the web's row gap less space1).
        if (error.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(start: valueStart),
            child: Text(error, key: c.key('error'), style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.danger)),
          ),
        // A disabled row's reason: in the error's place, muted; read as the row's hint.
        if (reason.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(start: valueStart),
            child: ExcludeSemantics(
              child: Text(reason, key: c.key('reason'), style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.textMuted)),
            ),
          ),
      ]));
    }

    final children = <Widget>[
      if (hasEmail) sendRow(emailText, value(email!), _email(s)),
      if (hasPhone) row([label(numberText), Expanded(child: value(phone!))]),
      if (visible.isNotEmpty) _messengerRow(context, visible, valueStart, compactBottom: showSms),
      if (showSms) sendRow(smsText, value(smsValue ?? s.contactSmsValue, key: const ValueKey('ui-contact-sms-value'), muted: smsDisabled), _sms(s)),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: children);
  }

  _Send _email(UiStrings s) => _Send(
        prefix: 'ui-contact',
        status: emailStatus,
        tickLabel: emailTickLabel,
        sentName: s.contactEmailSent,
        error: emailError,
        busy: emailBusy,
        onSend: onEmailSend,
        onRetry: onEmailRetry,
      );

  _Send _sms(UiStrings s) => _Send(
        prefix: 'ui-contact-sms',
        status: smsStatus,
        tickLabel: smsTickLabel,
        sentName: s.contactSmsSent,
        error: smsError,
        busy: smsBusy,
        // Never called while disabled.
        onSend: smsDisabled ? null : onSmsSend,
        onRetry: smsDisabled ? null : onSmsRetry,
        disabled: smsDisabled,
        reason: smsDisabledReason,
      );

  /// A disabled row (0.115.0) is a semantics container named by its label ("SMS": in columns the
  /// label text, in compact [name]), `enabled: false`, its reason as the hint (the web's group with
  /// aria-label, aria-disabled and aria-describedby). Enabled rows are left as they are.
  Widget _disabledSemantics(_Send c, Widget child, {String? name}) {
    if (!c.disabled) return child;
    final reason = c.shownReason;
    return Semantics(
      key: c.key('row'),
      container: true,
      enabled: false,
      label: name,
      hint: reason.isEmpty ? null : reason,
      child: child,
    );
  }

  /// Small icon-only buttons: 28px painted boxes, the first on the value column, 8 apart, never
  /// stretched. Each lays out as its 44px hit area, so neighbouring areas overlap by 8; each button
  /// takes the half of the overlap nearest to it ([_HitBand]), so a tap inside a painted box always
  /// reaches that button. The boxes sit 4 below the row's top (room for the badges).
  ///
  /// With [compactBottom] (a row follows: the SMS row) the row lays out as the web's: 4 + the 28 box,
  /// so the next row starts 8 under the boxes, while the 44px hit areas still reach 8 above and below
  /// the boxes ([_SlopBox] takes hits over its whole child, and those bands stay inside this column).
  Widget _messengerRow(BuildContext context, List<UiMessengerChannel> visible, double valueStart, {bool compactBottom = false}) {
    const hit = UiMessengerBrand.hitSm, box = UiMessengerBrand.heightSm;
    const inset = (hit - box) / 2; // 8: the hit area around the painted box
    if (compactBottom) {
      return _SlopBox(
        height: messengerBadgeRoom + box,
        childTop: messengerBadgeRoom - inset,
        child: Padding(
          key: const ValueKey('ui-contact-messengers'),
          padding: EdgeInsetsDirectional.only(start: valueStart - inset),
          child: Align(alignment: AlignmentDirectional.centerStart, child: _buttonStack(visible)),
        ),
      );
    }
    // The hit area leaves 8 above the box; the row wants 4, so it moves up 4 into the gap above. The
    // translation is outermost so hits in that band reach the buttons (a Transform doesn't check its
    // own bounds; a Padding would).
    return Transform.translate(
      offset: const Offset(0, -(inset - messengerBadgeRoom)),
      child: Padding(
        key: const ValueKey('ui-contact-messengers'),
        padding: EdgeInsetsDirectional.only(start: valueStart - inset),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: _buttonStack(visible),
        ),
      ),
    );
  }

  /// The buttons' 44px hit areas at a 36 pitch (28 boxes 8 apart), each taking the half of an
  /// overlap nearest to it ([_HitBand]); as wide as the hit areas, 44 tall.
  Widget _buttonStack(List<UiMessengerChannel> visible) {
    const hit = UiMessengerBrand.hitSm, box = UiMessengerBrand.heightSm;
    const pitch = box + messengerGap; // 36
    const trim = (hit - pitch) / 2; // 4: half the overlap
    final n = visible.length;
    return SizedBox(
      width: pitch * (n - 1) + hit,
      height: hit,
      child: Stack(children: [
        for (var i = 0; i < n; i++)
          PositionedDirectional(
            start: pitch * i,
            top: 0,
            width: hit,
            height: hit,
            child: _HitBand(
              startTrim: i > 0 ? trim : 0,
              endTrim: i < n - 1 ? trim : 0,
              child: UiMessengerButton(
                key: ValueKey(visible[i].app),
                app: visible[i].app,
                size: UiMessengerSize.sm,
                compact: UiMessengerCompact.on,
                ticked: visible[i].ticked,
                tickLabel: visible[i].tickLabel,
                semanticLabel: visible[i].semanticLabel,
                onPressed: onMessengerPressed == null ? null : () => onMessengerPressed!(visible[i].app),
              ),
            ),
          ),
      ]),
    );
  }

  /// The painted width of [n] small buttons 8 apart.
  static double buttonsWidth(int n) => n == 0 ? 0 : UiMessengerBrand.heightSm * n + messengerGap * (n - 1);

  /// The compact layout's line height (the small buttons' painted box).
  static const double compactLineHeight = 28;

  /// The compact layout's leading icon size, and its gap to the value.
  static const double compactIcon = 16;

  Widget _compact(BuildContext context) {
    final t = context.ui;
    final s = context.uiStrings;
    final hasEmail = (email ?? '').isNotEmpty;
    final hasPhone = (phone ?? '').isNotEmpty;
    final visible = hasPhone ? [for (final m in messengers) if (!m.hidden) m] : const <UiMessengerChannel>[];
    final valueStyle = context.uiText.body.copyWith(fontSize: t.fontSizeMd, height: 20 / t.fontSizeMd, color: t.text);
    final indent = compactIcon + t.space2; // 24: where the value's text starts

    Widget icon(UiIconData data) => ExcludeSemantics(child: UiIcon(data, size: compactIcon, color: t.textMuted));
    // The visible word is gone, so screen readers hear "Email, aisha@example.com".
    Widget value(String text, String name, Key key, {bool muted = false}) => UiTooltip(
          message: text,
          child: Semantics(
            label: '$name, $text',
            excludeSemantics: true,
            child: Text(text, key: key, style: muted ? valueStyle.copyWith(color: t.textMuted) : valueStyle, maxLines: 1, overflow: TextOverflow.ellipsis, softWrap: false),
          ),
        );
    Widget line(List<Widget> children) => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: compactLineHeight),
          child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: children),
        );

    // A line for a message the server sends: icon, value, the state right after it, the error under it.
    Widget sendLine(UiIconData iconData, Widget valueWidget, _Send c, {String? name}) {
      final error = c.shownError;
      final reason = c.shownReason;
      return _disabledSemantics(c, Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
        line([
          icon(iconData),
          SizedBox(width: t.space2),
          // Loose: the state sits right after the text and the text only shrinks when it must.
          Flexible(child: valueWidget),
          SizedBox(width: t.space2),
          // Disabled: an empty state slot.
          KeyedSubtree(key: c.key('status'), child: c.disabled ? const SizedBox.shrink() : _compactStatus(context, c)),
        ]),
        if (error.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(start: indent),
            child: Text(error, key: c.key('error'), style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.danger)),
          ),
        if (reason.isNotEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(start: indent),
            child: ExcludeSemantics(
              child: Text(reason, key: c.key('reason'), style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: t.textMuted)),
            ),
          ),
      ]), name: name);
    }

    final children = <Widget>[];
    if (hasEmail) {
      children.add(sendLine(HugeIcons.strokeRoundedMail01, value(email!, emailLabel ?? s.contactEmail, const ValueKey('ui-contact-value')), _email(s)));
    }
    if (hasPhone) {
      final numberName = numberLabel ?? s.contactNumber;
      final buttons = visible.isEmpty
          ? null
          : _SlopBox(key: const ValueKey('ui-contact-messengers'), hSlop: (UiMessengerBrand.hitSm - UiMessengerBrand.heightSm) / 2, height: UiMessengerBrand.heightSm, child: _buttonStack(visible));
      children.add(LayoutBuilder(builder: (context, box) {
        Widget number() => value(phone!, numberName, const ValueKey('ui-contact-value'));
        if (buttons == null) return line([icon(HugeIcons.strokeRoundedSmartPhone01), SizedBox(width: t.space2), Flexible(child: number())]);
        // The buttons fit after the number when its whole text, a gap and the buttons fit beside the icon.
        final p = TextPainter(
          text: TextSpan(text: phone, style: valueStyle),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 1,
        )..layout();
        final need = p.width + t.space2 + buttonsWidth(visible.length);
        p.dispose();
        final fits = need <= box.maxWidth - indent;
        if (fits) {
          return line([
            icon(HugeIcons.strokeRoundedSmartPhone01),
            SizedBox(width: t.space2),
            // It fits: the number keeps its width at the start and the buttons go to the end. (A loose
            // Flexible beside a Spacer would leave half the free space unused.)
            Expanded(child: Align(alignment: AlignmentDirectional.centerStart, child: number())),
            SizedBox(width: t.space2),
            buttons,
          ]);
        }
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
          line([icon(HugeIcons.strokeRoundedSmartPhone01), SizedBox(width: t.space2), Flexible(child: number())]),
          Padding(
            padding: EdgeInsetsDirectional.only(start: indent),
            child: Align(alignment: AlignmentDirectional.centerStart, child: buttons),
          ),
        ]);
      }));
    }
    if (sms && hasPhone) {
      final text = smsValue ?? s.contactSmsValue;
      children.add(sendLine(HugeIcons.strokeRoundedMessage01, value(text, smsLabel ?? s.contactSms, const ValueKey('ui-contact-sms-value'), muted: smsDisabled), _sms(s), name: smsLabel ?? s.contactSms));
    }
    return _SlopRoot(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: children),
    );
  }

  /// The compact state of the email or the SMS, right after its value.
  Widget _compactStatus(BuildContext context, _Send c) {
    final t = context.ui;
    if (c.busy) return UiSpinner(key: c.key('busy'));
    switch (c.status) {
      case UiSendStatus.sent || UiSendStatus.delivered:
        Widget tick = Semantics(
          key: c.key('sent'),
          container: true,
          label: c.tickLabel ?? c.sentName,
          child: ExcludeSemantics(child: UiIcon(HugeIcons.strokeRoundedTick02, size: 16, strokeWidth: 2, color: t.success)),
        );
        if (c.tickLabel != null && c.tickLabel!.isNotEmpty) tick = UiTooltip(message: c.tickLabel!, child: tick);
        return tick;
      case UiSendStatus.failed || UiSendStatus.bounced:
      case UiSendStatus.none || UiSendStatus.skipped:
        // The small button keeps its touch target (48 on phones) but the line stays its painted height.
        return _SlopBox(height: UiSize.sm.height(t), child: _status(context, c));
    }
  }

  /// The status of the email or the SMS: a spinner, a tick, Retry (described by the error) or Send.
  Widget _status(BuildContext context, _Send c) {
    final t = context.ui;
    final s = context.uiStrings;
    if (c.busy) return UiSpinner(key: c.key('busy'));
    switch (c.status) {
      case UiSendStatus.sent || UiSendStatus.delivered:
        Widget tick = Semantics(
          key: c.key('sent'),
          container: true,
          label: c.tickLabel ?? c.sentName,
          child: SizedBox(
            width: statusMinWidth,
            height: rowMinHeight,
            child: Center(child: ExcludeSemantics(child: UiIcon(HugeIcons.strokeRoundedTick02, size: 20, strokeWidth: 2, color: t.success))),
          ),
        );
        if (c.tickLabel != null && c.tickLabel!.isNotEmpty) tick = UiTooltip(message: c.tickLabel!, child: tick);
        return tick;
      case UiSendStatus.failed || UiSendStatus.bounced:
        final error = c.shownError;
        return UiButton(
          key: c.key('retry'),
          label: s.contactRetry,
          size: UiSize.sm,
          variant: UiButtonVariant.outline,
          semanticHint: error.isEmpty ? null : error,
          onPressed: c.onRetry,
        );
      case UiSendStatus.none || UiSendStatus.skipped:
        return UiButton(
          key: c.key('send'),
          label: s.contactSend,
          size: UiSize.sm,
          variant: UiButtonVariant.outline,
          onPressed: c.onSend,
        );
    }
  }
}

/// Takes hits only between [startTrim] from its start edge and [endTrim] from its end edge, so two
/// overlapping hit areas split their overlap down the middle.
class _HitBand extends SingleChildRenderObjectWidget {
  const _HitBand({required this.startTrim, required this.endTrim, required super.child});

  final double startTrim, endTrim;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderHitBand(startTrim, endTrim, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderHitBand r) => r
    ..startTrim = startTrim
    ..endTrim = endTrim
    ..direction = Directionality.of(context);
}

class _RenderHitBand extends RenderProxyBox {
  _RenderHitBand(this.startTrim, this.endTrim, this.direction);

  double startTrim, endTrim;
  TextDirection direction;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final left = direction == TextDirection.ltr ? startTrim : endTrim;
    final right = direction == TextDirection.ltr ? endTrim : startTrim;
    if (position.dx < left || position.dx >= size.width - right) return false;
    return super.hitTest(result, position: position);
  }
}

/// A box laid out [hSlop] narrower than its child on each side and no taller than [height], with the
/// child centred over it and taking hits over the child's whole area: the small buttons' 44px hit
/// areas around their 28px painted boxes (and a small button's 48dp touch target around its 26px
/// box) without making the line taller. Hits outside its own line reach it through [_SlopRoot].
class _SlopBox extends SingleChildRenderObjectWidget {
  const _SlopBox({super.key, this.hSlop = 0, required this.height, this.childTop, required super.child});

  final double hSlop;
  final double height;

  /// Where the child's top sits in the box; default centred.
  final double? childTop;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlopBox(hSlop, height, childTop);

  @override
  void updateRenderObject(BuildContext context, _RenderSlopBox r) => r
    ..hSlop = hSlop
    ..maxHeight = height
    ..childTop = childTop;
}

class _RenderSlopBox extends RenderShiftedBox {
  _RenderSlopBox(this._hSlop, this._maxHeight, this._childTop) : super(null);

  double _hSlop, _maxHeight;
  double? _childTop;
  set childTop(double? v) {
    if (v == _childTop) return;
    _childTop = v;
    markNeedsLayout();
  }

  set hSlop(double v) {
    if (v == _hSlop) return;
    _hSlop = v;
    markNeedsLayout();
  }

  set maxHeight(double v) {
    if (v == _maxHeight) return;
    _maxHeight = v;
    markNeedsLayout();
  }

  _RenderSlopRoot? _root;

  /// Where it takes hits, in its own coordinates: the child's whole area.
  Rect get slopRect {
    final c = child;
    if (c == null || !c.hasSize) return Offset.zero & size;
    return (c.parentData! as BoxParentData).offset & c.size;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    RenderObject? p = parent;
    while (p != null && p is! _RenderSlopRoot) {
      p = p.parent;
    }
    _root = p as _RenderSlopRoot?;
    _root?._boxes.add(this);
  }

  @override
  void detach() {
    _root?._boxes.remove(this);
    _root = null;
    super.detach();
  }

  Size _own(Size c) => Size(c.width - 2 * _hSlop, c.height < _maxHeight ? c.height : _maxHeight);

  @override
  void performLayout() {
    final c = child!;
    c.layout(BoxConstraints(maxWidth: constraints.maxWidth + 2 * _hSlop), parentUsesSize: true);
    final own = _own(c.size);
    size = constraints.constrain(own);
    (c.parentData! as BoxParentData).offset = Offset(-_hSlop, _childTop ?? -(c.size.height - size.height) / 2);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      constraints.constrain(_own(child!.getDryLayout(BoxConstraints(maxWidth: constraints.maxWidth + 2 * _hSlop))));

  @override
  double computeMinIntrinsicWidth(double height) => (child?.getMinIntrinsicWidth(double.infinity) ?? 0) - 2 * _hSlop;
  @override
  double computeMaxIntrinsicWidth(double height) => (child?.getMaxIntrinsicWidth(double.infinity) ?? 0) - 2 * _hSlop;
  @override
  double computeMinIntrinsicHeight(double width) => _own(Size(0, child?.getMinIntrinsicHeight(double.infinity) ?? 0)).height;
  @override
  double computeMaxIntrinsicHeight(double width) => _own(Size(0, child?.getMaxIntrinsicHeight(double.infinity) ?? 0)).height;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!slopRect.contains(position)) return false;
    if (hitTestChildren(result, position: position)) {
      result.add(BoxHitTestEntry(this, position));
      return true;
    }
    return false;
  }
}

/// The compact block's root: a hit inside a [_SlopBox]'s area but outside the line holding it (the
/// 8 above or below a 28px line) goes straight to that box, since the lines in between only take
/// hits inside their own bounds.
class _SlopRoot extends SingleChildRenderObjectWidget {
  const _SlopRoot({required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderSlopRoot();
}

class _RenderSlopRoot extends RenderProxyBox {
  final Set<_RenderSlopBox> _boxes = {};

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    for (final b in _boxes.toList().reversed) {
      if (!b.attached || !b.hasSize) continue;
      final toBox = b.getTransformTo(this);
      final inverse = Matrix4.tryInvert(toBox);
      if (inverse == null) continue;
      final local = MatrixUtils.transformPoint(inverse, position);
      if (!b.slopRect.contains(local)) continue;
      final hit = result.addWithRawTransform(transform: inverse, position: position, hitTest: (r, p) => b.hitTest(r, position: p));
      if (hit) {
        result.add(BoxHitTestEntry(this, position));
        return true;
      }
    }
    return super.hitTest(result, position: position);
  }
}

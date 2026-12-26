import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/semantics.dart' show SemanticsRole;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../core/icon.dart';
import '../core/interactive.dart';
import '../core/link_scope.dart';
import '../forms/text/text_core.dart';
import '../forms/text/text_dir.dart';
import '../tabs/tabs.dart';
import '../theme/theme.dart';

/// How [UiChatWidget] renders its launcher: expanding pill, corner button, or draggable head.
enum UiChatLauncher { hover, floating, draggable }

/// Which horizontal side [UiChatWidget] docks to (logical: mirrors in RTL).
enum UiChatPosition { start, end }

/// The [UiChatWidget] launcher's size: [sm] is a 52px bubble, [md] 64px. The hover pill keeps its
/// height and only takes the smaller icon.
enum UiChatLauncherSize { sm, md }

/// Room kept free between the window's edges and [UiChatWidget], in logical pixels. An edge left
/// null keeps its usual gap (docked: 24 at the bottom and side; draggable: 16 on every side).
@immutable
class UiChatInsets {
  const UiChatInsets({this.top, this.bottom, this.side});

  /// Above the chat; the open panel stops here (16 when null).
  final double? top;

  /// Below the chat, such as an open sheet or a toolbar. Safe-area padding still adds to it.
  final double? bottom;

  /// The docked side; for the draggable bubble, both sides.
  final double? side;

  @override
  bool operator ==(Object other) =>
      other is UiChatInsets && other.top == top && other.bottom == bottom && other.side == side;

  @override
  int get hashCode => Object.hash(top, bottom, side);

  @override
  String toString() => 'UiChatInsets(top: $top, bottom: $bottom, side: $side)';
}

/// Why a [UiChatWidget.preview] went away: its time was up, the person closed it, or the chat was opened.
enum UiChatPreviewCloseReason { timeout, dismissed, opened }

/// One quick-reply chip in [UiChatActions].
class UiChatAction {
  const UiChatAction({required this.id, required this.label});
  final String id;
  final String label;
}

/// `ui-chat-actions`: wrapping row of quick-reply chips.
class UiChatActions extends StatelessWidget {
  const UiChatActions({
    super.key,
    this.actions = const [],
    this.disabled = false,
    this.onPick,
  });

  final List<UiChatAction> actions;
  final bool disabled;
  final ValueChanged<String>? onPick;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return Wrap(
      spacing: t.space2,
      runSpacing: t.space2,
      children: [
        for (final action in actions)
          UiInteractive(
            onTap: disabled ? null : () => onPick?.call(action.id),
            enabled: !disabled,
            semanticLabel: action.label,
            builder: (context, s) {
              final bg = s.hovered && !disabled
                  ? Color.lerp(t.surface, t.primary, 0.08)!
                  : t.surface;
              final border = s.hovered && !disabled
                  ? t.primary
                  : Color.lerp(t.border, t.primary, 0.45)!;
              return Opacity(
                opacity: disabled ? 0.5 : 1,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 36),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: bg,
                    border: Border.all(color: border),
                    borderRadius: BorderRadius.circular(t.radiusPill),
                    boxShadow: s.focused ? t.focusRing : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        action.label,
                        style: context.uiText.body.copyWith(
                          fontSize: t.fontSizeSm,
                          color: t.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}

/// `ui-chat-typing`: three-dot typing indicator shaped like an incoming bubble, with a live region.
class UiChatTyping extends StatefulWidget {
  const UiChatTyping({super.key, this.label = 'Assistant is typing'});

  final String label;

  @override
  State<UiChatTyping> createState() => _UiChatTypingState();
}

class _UiChatTypingState extends State<UiChatTyping> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.uiAnimate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final theme = context.uiTheme;
    final big = theme.radius(t.radiusLg);
    final small = theme.radius(t.radiusXs);
    final animate = context.uiAnimate;
    return Semantics(
      liveRegion: true,
      label: widget.label,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: t.surfaceRaised,
            border: Border.all(color: t.border),
            borderRadius: BorderRadiusDirectional.only(
              topStart: Radius.circular(big),
              topEnd: Radius.circular(big),
              bottomStart: Radius.circular(small),
              bottomEnd: Radius.circular(big),
            ),
          ),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  for (var i = 0; i < 3; i++) _dot(t, animate, i),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _dot(UiTokens t, bool animate, int index) {
    double opacity = 0.6;
    double dy = 0;
    if (animate) {
      final phase = ((_controller.value - index * 0.125) % 1.0 + 1.0) % 1.0;
      if (phase < 0.6) {
        final wave = math.sin(phase / 0.6 * math.pi);
        opacity = 0.3 + 0.7 * wave;
        dy = -3.0 * wave;
      } else {
        opacity = 0.3;
      }
    }
    return Transform.translate(
      offset: Offset(0, dy),
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: t.textMuted, shape: BoxShape.circle),
        ),
      ),
    );
  }
}

/// `ui-chat-source`: a small citation chip/link to place inside or under an assistant bubble.
class UiChatSource extends StatelessWidget {
  const UiChatSource({super.key, required this.label, this.href, this.onTap});

  final String label;
  final String? href;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final interactive = onTap != null || href != null;
    final tap = onTap ?? (href != null ? () => UiLinkScope.maybeOf(context)?.navigate(href!) : null);

    Widget chip(bool hovered, bool focused) => Container(
          padding: const EdgeInsets.fromLTRB(7, 3, 9, 3),
          decoration: BoxDecoration(
            color: t.surface,
            border: Border.all(color: hovered ? t.borderStrong : t.border),
            borderRadius: BorderRadius.circular(t.radiusPill),
            boxShadow: focused ? t.focusRing : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: [
              UiIcon(HugeIcons.strokeRoundedLink01, size: 13, color: hovered ? t.text : t.textSecondary),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.uiText.body.copyWith(
                    fontSize: 12,
                    color: hovered ? t.text : t.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );

    if (!interactive) {
      return Semantics(label: label, child: chip(false, false));
    }

    return UiInteractive(
      onTap: tap,
      link: href != null && onTap == null,
      semanticLabel: label,
      minTouchSize: Size.zero,
      builder: (context, s) => chip(s.hovered, s.focused),
    );
  }
}

/// `ui-chat-composer`: multiline auto-growing input (Enter sends, Shift+Enter newline) with
/// optional attach button and round 44px send button.
class UiChatComposer extends StatefulWidget {
  const UiChatComposer({
    super.key,
    this.attach = false,
    this.disabled = false,
    this.busy = false,
    this.placeholder = 'Ask a question…',
    this.inputLabel = 'Message',
    this.attachLabel = 'Attach a document',
    this.sendLabel = 'Send',
    this.onSend,
    this.onAttach,
  });

  final bool attach;
  final bool disabled;
  final bool busy;
  final String placeholder;
  final String inputLabel;
  final String attachLabel;
  final String sendLabel;
  final ValueChanged<String>? onSend;
  final VoidCallback? onAttach;

  @override
  State<UiChatComposer> createState() => _UiChatComposerState();
}

class _UiChatComposerState extends State<UiChatComposer> {
  final TextEditingController _controller = TextEditingController();
  late final FocusNode _focusNode = FocusNode(
    debugLabel: 'chat composer',
    onKeyEvent: (node, event) {
      if (event is KeyDownEvent &&
          (event.logicalKey == LogicalKeyboardKey.enter || event.logicalKey == LogicalKeyboardKey.numpadEnter)) {
        final shift = HardwareKeyboard.instance.isShiftPressed;
        if (!shift) {
          _submit();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    },
  );
  bool _focused = false;
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocus);
    _controller.addListener(_onText);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocus);
    _controller.removeListener(_onText);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocus() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  void _onText() {
    final next = _controller.text.trim().isNotEmpty;
    if (next != _hasText && mounted) setState(() => _hasText = next);
  }

  void _submit() {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.disabled || widget.busy) return;
    widget.onSend?.call(text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final inactive = widget.disabled || widget.busy;
    final canSend = !inactive && _hasText;
    final style = context.uiText.body.copyWith(fontSize: t.fontSizeMd, height: 20 / 15, color: t.text);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
      decoration: BoxDecoration(
        color: t.surface,
        border: Border(top: BorderSide(color: t.borderSubtle)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        spacing: 6,
        children: [
          if (widget.attach)
            UiInteractive(
              onTap: inactive ? null : widget.onAttach,
              enabled: !inactive,
              semanticLabel: widget.attachLabel,
              builder: (context, s) => Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: s.hovered && !inactive ? t.surfaceHover : null,
                  shape: BoxShape.circle,
                ),
                child: UiIcon(
                  HugeIcons.strokeRoundedAttachment01,
                  size: 22,
                  color: inactive ? t.textDisabled : t.icon,
                ),
              ),
            ),
          Expanded(
            child: UiFieldFrame(
              focused: _focused,
              enabled: !inactive,
              borderRadius: 22,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Semantics(
                label: widget.inputLabel,
                textField: true,
                multiline: true,
                child: UiFieldDirection(
                  dir: UiTextDir.auto,
                  controller: _controller,
                  child: Stack(
                    alignment: AlignmentDirectional.centerStart,
                    children: [
                      if (_controller.text.isEmpty)
                        IgnorePointer(
                          child: Text(
                            widget.placeholder,
                            style: style.copyWith(color: t.textMuted),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      EditableText(
                        controller: _controller,
                        focusNode: _focusNode,
                        style: style,
                        cursorColor: t.primary,
                        backgroundCursorColor: t.surface,
                        maxLines: 5,
                        minLines: 1,
                        readOnly: inactive,
                        keyboardType: TextInputType.multiline,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          UiInteractive(
            onTap: canSend ? _submit : null,
            enabled: canSend,
            semanticLabel: widget.sendLabel,
            builder: (context, s) => Transform.scale(
              scaleX: isRtl ? -1 : 1,
              child: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: canSend ? t.primary : t.surfaceSubtle,
                  shape: BoxShape.circle,
                  boxShadow: s.focused ? t.focusRing : null,
                ),
                child: UiIcon(
                  HugeIcons.strokeRoundedSent,
                  size: 22,
                  color: canSend ? t.primaryContrast : t.textDisabled,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The name of the chat's own tab in [UiChatWidget.tab].
const String _chatTab = 'chat';

/// `ui-chat-panel`: another tab in a [UiChatWidget], beside the chat (0.145.0). [child] scrolls by
/// itself and [footer] stays below it, above the phone's keyboard. A plain panel: it opens at its
/// top, never jumps to its end, and nothing in it is announced as a message. It is built when it is
/// first opened and keeps its state from then on.
@immutable
class UiChatPanel {
  const UiChatPanel({
    required this.value,
    required this.label,
    required this.child,
    this.footer,
    this.badge,
    this.badgeLabel,
    this.busy = false,
  }) : assert(value != _chatTab, "'chat' is the chat's own tab");

  /// Its name in [UiChatWidget.tab]. Not 'chat', which is the chat's own.
  final String value;

  /// The words on its tab.
  final String label;
  final Widget child;
  final Widget? footer;

  /// A small count after the label; nothing shows for null, '' or '0'.
  final String? badge;

  /// What a screen reader hears for the badge ("2 new"); the count itself when null.
  final String? badgeLabel;

  /// Something is working in this tab: a small ring turns beside its label.
  final bool busy;
}

/// `ui-chat-widget`: corner launcher (floating, hover pill, or draggable head) that opens a chat
/// panel with header, optional notice line, auto-scrolling message log, quick-actions slot, and
/// composer footer slot.
///
/// Over an app's own bars, [insets] keeps the launcher and panel clear of a toolbar or a sheet and
/// follows them as they change; [size] `sm` is a 52px bubble; [busy] turns a ring around the closed
/// launcher while the assistant works. Escape closes the panel only while focus is in the widget, and
/// with [closeOnBack] the system back closes it too. Tapping the header's avatar closes the panel, as the
/// arrow does. A log showing its newest message stays at the end when a message arrives or its height
/// changes.
///
/// Message preview: set [preview] to a new message's text and it shows in a small bubble beside the
/// closed launcher for [previewDuration], then fades into the [unread] badge. Give each message its own
/// [previewId] (or set [preview] back to null in between) so the same words sent twice show twice.
///
/// Tabs (0.145): with [panels] a strip shows under the header, the chat first ([chatLabel]), then each
/// panel. [tab] is the open one, 'chat' or a panel's value; the others keep their scroll place and what
/// was typed. Without a panel there is no strip. A pressed preview opens the chat, the launcher the last tab.
class UiChatWidget extends StatefulWidget {
  const UiChatWidget({
    super.key,
    required this.child,
    this.open = false,
    this.onOpenChanged,
    this.position = UiChatPosition.end,
    this.unread = 0,
    this.title = 'Assistant',
    this.subtitle,
    this.notice,
    this.launcherLabel = 'Open the assistant',
    this.closeLabel = 'Close the assistant',
    this.launcher = UiChatLauncher.floating,
    this.label = 'Ask the Assistant',
    this.hint = 'Questions, or help with an application',
    this.teaser,
    this.avatar,
    this.headerActions,
    this.quickActions,
    this.footer,
    this.onDismissed,
    this.onTeaserDismissed,
    this.onPositionChanged,
    this.insets = const UiChatInsets(),
    this.size = UiChatLauncherSize.md,
    this.busy = false,
    this.busyLabel = 'Working',
    this.closeOnBack = false,
    this.preview,
    this.previewId,
    this.previewDuration = const Duration(seconds: 6),
    this.previewCloseLabel = 'Dismiss the message',
    this.onPreviewClosed,
    this.panels = const [],
    this.tab,
    this.onTabChanged,
    this.chatLabel = 'Chat',
  });

  final Widget child;
  final bool open;
  final ValueChanged<bool>? onOpenChanged;
  final UiChatPosition position;
  final int unread;
  final String title;
  final String? subtitle;
  final String? notice;
  final String launcherLabel;
  final String closeLabel;
  final UiChatLauncher launcher;
  final String label;
  final String hint;
  final String? teaser;
  final Widget? avatar;
  final Widget? headerActions;
  final Widget? quickActions;
  final Widget? footer;
  final VoidCallback? onDismissed;
  final VoidCallback? onTeaserDismissed;
  final ValueChanged<Offset>? onPositionChanged;
  final UiChatInsets insets;
  final UiChatLauncherSize size;

  /// The assistant is working: a ring turns around the launcher while the panel is closed.
  final bool busy;

  /// Read after [launcherLabel] while [busy] and closed.
  final String busyLabel;

  /// While the panel is open, the system back (button or gesture) closes it instead of leaving the
  /// page. It works through the enclosing route, so the widget must be inside one, and it needs
  /// [onOpenChanged]: without it back is left alone.
  final bool closeOnBack;

  /// A new message's text, shown in a small bubble beside the closed launcher for [previewDuration];
  /// the [unread] badge waits until it has gone. It shows when this becomes a new non-empty text (also
  /// a first one), or when [previewId] changes. Arriving while the chat is open, it is not shown later
  /// either. Back to null takes it away. Plain text, cut after three lines; it is announced in full, so
  /// keep it to a sentence or two.
  final String? preview;

  /// The message's own id. With it, the same words sent twice show twice (else set [preview] to null
  /// in between).
  final Object? previewId;

  /// How long the preview stays; hovering or focusing it stops the clock. Zero keeps it until it is
  /// closed.
  final Duration previewDuration;
  final String previewCloseLabel;

  /// The preview went away by itself, was closed, or the chat was opened; not when the app took it away.
  final ValueChanged<UiChatPreviewCloseReason>? onPreviewClosed;

  /// More tabs beside the chat. When the open one is taken out, the chat shows again.
  final List<UiChatPanel> panels;

  /// The open tab: 'chat', or the value of a panel. Null: the widget keeps it itself.
  final String? tab;
  final ValueChanged<String>? onTabChanged;

  /// The words on the chat's own tab, shown once there are [panels].
  final String chatLabel;

  @override
  State<UiChatWidget> createState() => _UiChatWidgetState();
}

class _UiChatWidgetState extends State<UiChatWidget> {
  bool _teaserGone = false;
  bool _hidden = false;
  bool _dragging = false;
  /// Where the draggable head is while it is dragged.
  Offset? _dragOffset;

  /// Where the person left it: a side and a height. [UiChatWidget.insets] move the head that is
  /// drawn, never these, so it goes back when there is room again.
  bool? _restLeft;
  double? _restY;
  final ScrollController _scroll = _LogController();
  final FocusNode _panelFocus = FocusNode(debugLabel: 'chat panel');
  final FocusNode _launcherFocus = FocusNode(debugLabel: 'chat launcher');

  /// The text in the preview bubble, still set while it fades out ([_previewLeaving]).
  String? _previewText;
  bool _previewLeaving = false;

  /// A preview has come and gone, so the badge takes over from it with a small pop.
  bool _previewed = false;
  bool _previewHovered = false;
  bool _previewFocused = false;
  Duration _previewLeft = Duration.zero;
  Timer? _previewTick;

  static const Duration _previewStep = Duration(milliseconds: 100);

  bool get _previewUp => _previewText != null && !_previewLeaving;

  String _ownTab = _chatTab;

  /// Panels opened at least once: the others aren't built yet.
  final Set<String> _opened = {};

  /// Around each tab's body, and what had the focus in it when the app, not the person, opened another.
  final Map<String, FocusNode> _tabFocus = {};
  final Map<String, FocusNode> _focusIn = {};
  bool _picked = false;

  FocusNode _tabNode(String tab) =>
      _tabFocus.putIfAbsent(tab, () => FocusNode(debugLabel: 'chat tab $tab', canRequestFocus: false, skipTraversal: true));

  /// The tab that shows: the one asked for, or the chat while there is no such panel.
  String _shownIn(UiChatWidget w) {
    final tab = w.tab ?? _ownTab;
    return w.panels.any((p) => p.value == tab) ? tab : _chatTab;
  }

  /// The tab drawn now, kept to see it change.
  late String _shown = _shownIn(widget);

  void _syncTab() {
    final now = _shownIn(widget);
    if (now == _shown) return;
    if (widget.open) _moveFocus(_shown, now);
    _shown = now;
  }

  void _setTab(String tab) {
    if (tab == (widget.tab ?? _ownTab)) return;
    setState(() {
      _ownTab = tab;
      _syncTab();
    });
    widget.onTabChanged?.call(tab);
  }

  void _pickTab(int index) {
    // The focus stays out of the new tab: on a phone it would bring the keyboard up.
    _picked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _picked = false);
    _setTab(index == 0 ? _chatTab : widget.panels[index - 1].value);
  }

  /// The person was in [from]: a hidden field can't keep the focus, so it goes to where it last was in
  /// [to], or to the panel itself.
  void _moveFocus(String from, String to) {
    final focused = FocusManager.instance.primaryFocus;
    if (focused == null || !focused.ancestors.contains(_tabFocus[from])) return;
    if (!_picked) _focusIn[from] = focused;
    final kept = _picked ? null : _focusIn[to];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.open) return;
      (kept != null && kept.context != null && kept.ancestors.contains(_tabFocus[to]) ? kept : _panelFocus).requestFocus();
    });
  }

  // The next four change state without setState: they also run from didUpdateWidget.
  void _takePreview() {
    final text = widget.preview?.trim() ?? '';
    if (text.isEmpty) {
      if (_previewUp) _fadePreview();
      return;
    }
    if (widget.open || _hidden) return;
    _previewText = text;
    _previewLeaving = false;
    _previewLeft = widget.previewDuration;
    _previewTick?.cancel();
    _previewTick = widget.previewDuration > Duration.zero ? Timer.periodic(_previewStep, (_) => _onPreviewTick()) : null;
  }

  void _fadePreview() {
    _previewTick?.cancel();
    _previewTick = null;
    _previewed = true;
    _previewLeaving = true;
  }

  void _dropPreview() {
    _previewTick?.cancel();
    _previewTick = null;
    _previewText = null;
    _previewLeaving = false;
    _previewHovered = _previewFocused = false;
  }

  void _onPreviewTick() {
    if (_previewHovered || _previewFocused || _dragging) {
      // Let go near the end, it still stays a moment.
      if (_previewLeft < const Duration(seconds: 1)) _previewLeft = const Duration(seconds: 1);
      return;
    }
    _previewLeft -= _previewStep;
    if (_previewLeft <= Duration.zero) _endPreview(UiChatPreviewCloseReason.timeout);
  }

  void _endPreview(UiChatPreviewCloseReason reason) {
    if (!_previewUp) return;
    // Closed from the keyboard, the focus goes to what is left: the launcher.
    if (_previewFocused && reason == UiChatPreviewCloseReason.dismissed) _launcherFocus.requestFocus();
    setState(_fadePreview);
    widget.onPreviewClosed?.call(reason);
  }

  void _showNewest() {
    if (mounted && _scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
  }

  @override
  void initState() {
    super.initState();
    // Built already open, the log starts at its newest message, as when it is opened.
    if (widget.open) WidgetsBinding.instance.addPostFrameCallback((_) => _showNewest());
    _takePreview();
  }

  @override
  void didUpdateWidget(UiChatWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final asked = widget.tab ?? _ownTab;
    if (oldWidget.panels.any((p) => p.value == asked) && !widget.panels.any((p) => p.value == asked)) {
      _opened.remove(asked);
      _ownTab = _chatTab;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && (widget.tab == null || widget.tab == asked)) widget.onTabChanged?.call(_chatTab);
      });
    }
    _syncTab();
    if (widget.preview != oldWidget.preview || widget.previewId != oldWidget.previewId) _takePreview();
    if (widget.open != oldWidget.open) {
      if (widget.open) {
        final hadPreview = _previewUp;
        if (hadPreview) _previewed = true;
        _dropPreview();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (hadPreview) widget.onPreviewClosed?.call(UiChatPreviewCloseReason.opened);
          _panelFocus.requestFocus();
          _showNewest();
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _launcherFocus.requestFocus();
        });
      }
    }
  }

  @override
  void dispose() {
    _previewTick?.cancel();
    _scroll.dispose();
    _panelFocus.dispose();
    _launcherFocus.dispose();
    for (final node in _tabFocus.values) {
      node.dispose();
    }
    super.dispose();
  }

  bool get _small => widget.size == UiChatLauncherSize.sm;

  /// The launcher's height (and, unless it is the hover pill, its width).
  double get _extent => _small && widget.launcher != UiChatLauncher.hover ? 52 : 64;

  /// Where the draggable head may be. Resting, it keeps the insets (16 where none is given);
  /// dragged, it may go 8 closer to an edge.
  ({double minX, double maxX, double minY, double maxY}) _bounds(Size screen, {bool drag = false}) {
    final s = _extent;
    final slack = drag ? 8.0 : 0.0;
    double gap(double? v) => math.max(0.0, (v ?? 16.0) - slack);
    final side = math.min(gap(widget.insets.side), math.max(0.0, screen.width - s));
    final maxY = math.max(0.0, screen.height - s - gap(widget.insets.bottom));
    return (
      minX: side,
      maxX: math.max(side, screen.width - s - side),
      minY: math.min(gap(widget.insets.top), maxY),
      maxY: maxY,
    );
  }

  Offset _resolvedHead(Size screen) {
    if (_dragOffset != null) return _dragOffset!;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final onStart = widget.position == UiChatPosition.start;
    final onLeft = _restLeft ?? (isRtl ? !onStart : onStart);
    final b = _bounds(screen);
    return Offset(onLeft ? b.minX : b.maxX, (_restY ?? b.maxY).clamp(b.minY, b.maxY).toDouble());
  }

  void _setOpen(bool v) => widget.onOpenChanged?.call(v);

  bool get _takesBack => widget.closeOnBack && widget.open && widget.onOpenChanged != null;

  // Always wrapped, so turning [UiChatWidget.closeOnBack] or the panel on and off keeps the state below.
  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: !_takesBack,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _takesBack) _setOpen(false);
        },
        child: _buildWidget(context),
      );

  Widget _buildWidget(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    final isPhone = screen.width <= 600;
    final t = context.ui;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final atStart = widget.position == UiChatPosition.start;

    // Only an open panel or a preview takes Escape, and key events reach this only while focus is
    // inside; closed, the key is left to whatever is around the widget.
    final escape = <ShortcutActivator, VoidCallback>{
      if (widget.open) const SingleActivator(LogicalKeyboardKey.escape): () => _setOpen(false)
      else if (_previewUp)
        const SingleActivator(LogicalKeyboardKey.escape): () => _endPreview(UiChatPreviewCloseReason.dismissed),
    };
    // The height "as usual" for the panel; the insets only ever take away from it.
    final usualHeight = math.min(600.0, math.max(240.0, screen.height - 140));

    if (widget.open && isPhone) {
      return Positioned.fill(
        child: CallbackShortcuts(
          bindings: escape,
          child: _buildPanel(context, t, fullScreen: true, safePadding: media.padding),
        ),
      );
    }

    if (widget.launcher == UiChatLauncher.draggable) {
      final s = _extent;
      final head = _resolvedHead(screen);
      final headOnLeft = head.dx + s / 2 < screen.width / 2;
      final rest = _bounds(screen);
      final headUp = head.dy + s / 2 < screen.height / 2;
      final floor = math.min(widget.insets.bottom ?? 16.0, math.max(0.0, screen.height - s));
      final ceiling = math.min(widget.insets.top ?? 16.0, math.max(0.0, screen.height - floor));
      final panelHeight = math.max(0.0, math.min(usualHeight, screen.height - ceiling - floor));
      // Level with the head's bottom, moved as far as needed to stay between the insets.
      final panelBottom = math.max(floor, math.min(screen.height - head.dy - s, screen.height - ceiling - panelHeight));
      // A bottom inset lifts the drop target with the head, so it can still be reached.
      final dropLift = math.max(0.0, floor - 16);
      return Positioned.fill(
        child: CallbackShortcuts(
          bindings: escape,
          child: Stack(
            children: [
              if (widget.open)
                Positioned(
                  left: headOnLeft ? head.dx + s + 12 : null,
                  right: headOnLeft ? null : screen.width - head.dx + 12,
                  bottom: panelBottom,
                  child: _buildPanel(context, t, fullScreen: false, safePadding: EdgeInsets.zero, height: panelHeight),
                ),
              if (!_hidden)
                AnimatedPositioned(
                  duration: _dragging || !context.uiAnimate ? Duration.zero : t.motionBase,
                  curve: t.easeDecelerate,
                  left: head.dx,
                  top: head.dy,
                  child: GestureDetector(
                    onPanStart: (_) => setState(() {
                      _dragOffset = _resolvedHead(screen);
                      _dragging = true;
                    }),
                    onPanUpdate: (d) {
                      final next = _resolvedHead(screen) + d.delta;
                      final b = _bounds(screen, drag: true);
                      setState(() {
                        _dragOffset = Offset(
                          next.dx.clamp(b.minX, b.maxX).toDouble(),
                          next.dy.clamp(b.minY, b.maxY).toDouble(),
                        );
                      });
                    },
                    onPanEnd: (d) {
                      final cur = _resolvedHead(screen);
                      final dropCenter = Offset(screen.width / 2, screen.height - 56 - dropLift);
                      final headCenter = cur + Offset(s / 2, s / 2);
                      if ((headCenter - dropCenter).distance < 56) {
                        setState(() {
                          _dragging = false;
                          _dragOffset = null;
                          _hidden = true;
                        });
                        _endPreview(UiChatPreviewCloseReason.dismissed);
                        setState(_dropPreview);
                        widget.onDismissed?.call();
                        return;
                      }
                      final vx = d.velocity.pixelsPerSecond.dx;
                      final left = vx.abs() > 300 ? vx < 0 : headCenter.dx < screen.width / 2;
                      final y = cur.dy.clamp(rest.minY, rest.maxY).toDouble();
                      setState(() {
                        _dragging = false;
                        _dragOffset = null;
                        _restLeft = left;
                        _restY = y;
                      });
                      widget.onPositionChanged?.call(Offset(left ? rest.minX : rest.maxX, y));
                    },
                    child: _buildLauncher(context, t),
                  ),
                ),
              if (_previewText != null)
                AnimatedPositioned(
                  key: const ValueKey('ui-chat-preview-place'),
                  duration: _dragging || !context.uiAnimate ? Duration.zero : t.motionBase,
                  curve: t.easeDecelerate,
                  left: headOnLeft ? head.dx + s + _previewGap : null,
                  right: headOnLeft ? null : screen.width - head.dx + _previewGap,
                  top: headUp ? head.dy : null,
                  bottom: headUp ? null : screen.height - head.dy - s,
                  child: ConstrainedBox(
                    // The insets are kept on its far side too.
                    constraints: BoxConstraints(maxWidth: math.max(0.0, rest.maxX - rest.minX - _previewGap)),
                    child: _buildPreview(launcherLeft: headOnLeft, hangs: headUp),
                  ),
                ),
              if (_dragging)
                Positioned(
                  bottom: 28 + media.padding.bottom + dropLift,
                  left: screen.width / 2 - 28,
                  child: Container(
                    width: 56,
                    height: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: t.danger.withValues(alpha: 0.14),
                      border: Border.all(color: t.danger),
                      shape: BoxShape.circle,
                    ),
                    child: UiIcon(HugeIcons.strokeRoundedCancel01, size: 22, color: t.danger),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    final alignEnd = atStart ? (isRtl ? Alignment.bottomRight : Alignment.bottomLeft) : (isRtl ? Alignment.bottomLeft : Alignment.bottomRight);
    final crossAlign = atStart ? CrossAxisAlignment.start : CrossAxisAlignment.end;

    final extent = _extent;
    final dockedLeft = isRtl ? !atStart : atStart;
    final sideGap = widget.insets.side ?? t.space6;
    final room = math.max(0.0, screen.height - media.padding.vertical - extent);
    final bottomGap = math.min(widget.insets.bottom ?? t.space6, room);
    final topGap = math.min(widget.insets.top ?? 16.0, math.max(0.0, room - bottomGap));

    return Positioned.fill(
      child: CallbackShortcuts(
        bindings: escape,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            (dockedLeft ? sideGap : t.space6) + media.padding.left,
            topGap + media.padding.top,
            (dockedLeft ? t.space6 : sideGap) + media.padding.right,
            bottomGap + media.padding.bottom,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final above = _hidden ? 0.0 : extent + t.space3;
              final panelHeight = math.max(0.0, math.min(usualHeight, constraints.maxHeight - above));
              return Align(
                alignment: alignEnd,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: crossAlign,
                  spacing: t.space3,
                  children: [
                    if (widget.open)
                      _buildPanel(context, t, fullScreen: false, safePadding: EdgeInsets.zero, height: panelHeight),
                    if (widget.teaser != null &&
                        widget.teaser!.isNotEmpty &&
                        widget.launcher == UiChatLauncher.floating &&
                        !widget.open &&
                        !_teaserGone &&
                        _previewText == null)
                      _buildTeaser(context, t),
                    if (!_hidden)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (_previewText != null && !atStart)
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(end: _previewGap),
                                child: _buildPreview(launcherLeft: dockedLeft),
                              ),
                            ),
                          _buildLauncher(context, t),
                          if (_previewText != null && atStart)
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(start: _previewGap),
                                child: _buildPreview(launcherLeft: dockedLeft),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static const double _previewGap = 12;

  /// The preview, at least as tall as the launcher: a short one is level with it, a long one grows
  /// away from the window's edge.
  Widget _buildPreview({required bool launcherLeft, bool hangs = false}) => ConstrainedBox(
        constraints: BoxConstraints(minHeight: _extent, maxWidth: 260),
        child: Align(
          widthFactor: 1,
          heightFactor: 1,
          child: _ChatPreview(
            text: _previewText!,
            openLabel: '${widget.launcherLabel}: $_previewText',
            closeLabel: widget.previewCloseLabel,
            // Where the launcher is from here: it grows out of this corner, which is the tight one.
            corner: Alignment(launcherLeft ? -1 : 1, hangs ? -1 : 1),
            leaving: _previewLeaving,
            hidden: _dragging,
            onOpen: () {
              // The message is in the chat, whichever tab was open last.
              _setTab(_chatTab);
              _setOpen(true);
            },
            onClose: () => _endPreview(UiChatPreviewCloseReason.dismissed),
            onHover: (v) => _previewHovered = v,
            onFocus: (v) => _previewFocused = v,
            onGone: () {
              if (mounted && _previewLeaving) setState(_dropPreview);
            },
          ),
        ),
      );

  Widget _buildTeaser(BuildContext context, UiTokens t) {
    return Semantics(
      liveRegion: true,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: EdgeInsets.all(t.space3),
        decoration: BoxDecoration(
          color: t.surfaceRaised,
          border: Border.all(color: t.border),
          borderRadius: BorderRadius.circular(t.radiusLg),
          boxShadow: t.shadow2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: t.space2,
          children: [
            Flexible(
              child: Text(widget.teaser!, style: context.uiText.body.copyWith(fontSize: t.fontSizeSm)),
            ),
            UiInteractive(
              onTap: () {
                setState(() => _teaserGone = true);
                widget.onTeaserDismissed?.call();
              },
              semanticLabel: 'Dismiss',
              minTouchSize: const Size(28, 28),
              builder: (context, s) => SizedBox(
                width: 28,
                height: 28,
                child: Center(child: UiIcon(HugeIcons.strokeRoundedCancel01, size: 16, color: t.icon)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLauncher(BuildContext context, UiTokens t) {
    final working = widget.busy && !widget.open;
    final semanticLabel = working ? '${widget.launcherLabel}, ${widget.busyLabel}' : widget.launcherLabel;
    final extent = _extent;

    if (widget.launcher == UiChatLauncher.hover) {
      return UiInteractive(
        focusNode: _launcherFocus,
        onTap: () => _setOpen(!widget.open),
        semanticLabel: semanticLabel,
        builder: (context, s) {
          final expanded = s.hovered || s.focused;
          final pill = AnimatedContainer(
            duration: context.uiAnimate ? t.motionBase : Duration.zero,
            curve: t.easeStandard,
            height: 64,
            padding: EdgeInsetsDirectional.fromSTEB(_small ? 19 : 17, 0, expanded ? 22 : (_small ? 19 : 17), 0),
            decoration: BoxDecoration(
              color: t.primary,
              borderRadius: BorderRadius.circular(32),
              boxShadow: [...(expanded ? t.shadow3 : t.shadow2), if (s.focused) ...t.focusRing],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: expanded ? t.space3 : 0,
              children: [
                UiIcon(
                  widget.open ? HugeIcons.strokeRoundedArrowDown01 : HugeIcons.strokeRoundedSparkles,
                  size: _small ? 26 : 30,
                  color: t.primaryContrast,
                ),
                if (expanded)
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.label,
                        style: context.uiText.label.copyWith(fontSize: t.fontSizeMd, color: t.primaryContrast),
                      ),
                      Text(
                        widget.hint,
                        style: context.uiText.body.copyWith(
                          fontSize: 12,
                          color: t.primaryContrast.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              pill,
              // Around the pill's icon, inside the pill, as on the web.
              if (working)
                PositionedDirectional(
                  start: 3,
                  top: 3,
                  width: 58,
                  height: 58,
                  child: _ring(t.primaryContrast),
                ),
              if (_badgeShows) _badge(context, t),
            ],
          );
        },
      );
    }

    return UiInteractive(
      focusNode: _launcherFocus,
      onTap: () => _setOpen(!widget.open),
      semanticLabel: semanticLabel,
      builder: (context, s) => Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: extent,
            height: extent,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: t.primary,
              shape: BoxShape.circle,
              boxShadow: [...(s.hovered ? t.shadow3 : t.shadow2), if (s.focused) ...t.focusRing],
            ),
            child: UiIcon(
              widget.open ? HugeIcons.strokeRoundedArrowDown01 : HugeIcons.strokeRoundedAiChat02,
              size: _small ? 26 : (widget.open ? 30 : 32),
              color: t.primaryContrast,
            ),
          ),
          // 2.5px wide, 3px clear of the button.
          if (working)
            Positioned(left: -5.5, top: -5.5, right: -5.5, bottom: -5.5, child: _ring(t.accent)),
          if (_badgeShows) _badge(context, t),
        ],
      ),
    );
  }

  bool get _badgeShows => widget.unread > 0 && !widget.open && !_previewUp;

  Widget _badge(BuildContext context, UiTokens t) {
    final badge = Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: t.accent,
        borderRadius: BorderRadius.circular(t.radiusPill),
        border: Border.all(color: t.surface, width: 2),
      ),
      child: Text(
        widget.unread > 99 ? '99+' : '${widget.unread}',
        style: context.uiText.label.copyWith(fontSize: 11, color: t.accentContrast),
      ),
    );
    return PositionedDirectional(
      top: -3,
      end: -3,
      child: _previewed && context.uiAnimate
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: t.motionBase,
              curve: t.easeSpring,
              child: badge,
              builder: (context, v, child) => Opacity(
                opacity: v.clamp(0.0, 1.0),
                child: Transform.scale(scale: 0.4 + 0.6 * v, child: child),
              ),
            )
          : badge,
    );
  }

  Widget _ring(Color color) => IgnorePointer(
        key: const ValueKey('ui-chat-launcher-ring'),
        child: _LauncherRing(color: color),
      );

  /// One tab, still laid out behind the open one: what was typed, its scroll place and its state stay.
  Widget _tabBody(String tab, String? label, Widget child) {
    final shown = tab == _shown;
    return Focus(
      key: ValueKey('ui-chat-tab-$tab'),
      focusNode: _tabNode(tab),
      includeSemantics: false,
      child: ExcludeFocus(
        excluding: !shown,
        child: Visibility(
          visible: shown,
          maintainState: true,
          maintainAnimation: true,
          maintainSize: true,
          child: Semantics(
            container: label != null,
            explicitChildNodes: label != null,
            role: label == null ? null : SemanticsRole.tabPanel,
            label: label,
            child: child,
          ),
        ),
      ),
    );
  }

  Widget _chatBody(UiTokens t, double safeBottom) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: EdgeInsets.all(t.space4),
              child: widget.child,
            ),
          ),
          if (widget.quickActions != null)
            Padding(
              padding: EdgeInsets.fromLTRB(t.space4, 0, t.space4, t.space3),
              child: widget.quickActions!,
            ),
          if (widget.footer != null)
            Padding(
              padding: EdgeInsets.only(bottom: safeBottom),
              child: widget.footer!,
            ),
        ],
      );

  Widget _panelBody(UiTokens t, UiChatPanel p, double safeBottom) {
    if (p.value == _shown) _opened.add(p.value);
    if (!_opened.contains(p.value)) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            padding: EdgeInsets.all(t.space4) + EdgeInsets.only(bottom: p.footer == null ? safeBottom : 0),
            child: p.child,
          ),
        ),
        if (p.footer != null)
          Container(
            padding: EdgeInsets.fromLTRB(t.space4, t.space3, t.space4, t.space3 + safeBottom),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: t.borderSubtle))),
            child: p.footer,
          ),
      ],
    );
  }

  Widget _buildPanel(
    BuildContext context,
    UiTokens t, {
    required bool fullScreen,
    required EdgeInsets safePadding,
    double? height,
  }) {
    final screen = MediaQuery.sizeOf(context);
    return Focus(
      focusNode: _panelFocus,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        scopesRoute: true,
        label: widget.title,
        child: Container(
          width: fullScreen ? screen.width : 380,
          height: fullScreen ? screen.height : height,
          decoration: BoxDecoration(
            color: t.surface,
            border: fullScreen ? null : Border.all(color: t.border),
            borderRadius: fullScreen ? BorderRadius.zero : BorderRadius.circular(t.radiusLg),
            boxShadow: fullScreen ? null : t.shadow3,
          ),
          clipBehavior: Clip.antiAlias,
          // Squeezed below its header and footer (large insets), the panel clips instead of overflowing.
          child: LayoutBuilder(
            builder: (context, box) {
              final strip = widget.panels.isNotEmpty;
              // What the phone's keyboard still covers, where the page around hasn't made room for it.
              final window = MediaQuery.of(context);
              final keyboard = fullScreen
                  ? math.max(0.0, math.min(window.viewInsets.bottom, box.maxHeight - (screen.height - window.viewInsets.bottom)))
                  : 0.0;
              final safeBottom = fullScreen && window.viewInsets.bottom == 0 ? safePadding.bottom : 0.0;
              final laidOut = fullScreen ? box.maxHeight - keyboard : math.max(box.maxHeight, strip ? 284.0 : 238.0);
              return OverflowBox(
                alignment: Alignment.topCenter,
                minHeight: laidOut,
                maxHeight: laidOut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: EdgeInsets.fromLTRB(
                        t.space3,
                        14 + (fullScreen ? safePadding.top : 0),
                        t.space3,
                        14,
                      ),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.borderSubtle))),
                      child: Row(
                        spacing: t.space3,
                        children: [
                          // A pointer shortcut for the arrow, which serves keyboards and screen readers.
                          ExcludeSemantics(
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                key: const ValueKey('ui-chat-avatar'),
                                behavior: HitTestBehavior.opaque,
                                excludeFromSemantics: true,
                                onTap: () => _setOpen(false),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: t.primary, shape: BoxShape.circle),
                                  child: widget.avatar ??
                                      UiIcon(HugeIcons.strokeRoundedSparkles, size: 26, color: t.primaryContrast),
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    widget.title,
                                    style: context.uiText.label.copyWith(fontSize: 16 * t.fontScale, color: t.text),
                                  ),
                                ),
                                if (widget.subtitle != null && widget.subtitle!.isNotEmpty)
                                  Text(
                                    widget.subtitle!,
                                    style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, color: t.textMuted),
                                  ),
                              ],
                            ),
                          ),
                          if (widget.headerActions != null) widget.headerActions!,
                          UiInteractive(
                            onTap: () => _setOpen(false),
                            semanticLabel: widget.closeLabel,
                            builder: (context, s) => Container(
                              width: 40,
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: s.hovered ? t.surfaceHover : null,
                                shape: BoxShape.circle,
                                boxShadow: s.focused ? t.focusRing : null,
                              ),
                              child: UiIcon(HugeIcons.strokeRoundedArrowDown01, size: 20, color: t.icon),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.notice != null && widget.notice!.isNotEmpty)
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: t.space4, vertical: t.space2),
                        decoration: BoxDecoration(
                          color: t.surfaceSubtle,
                          border: Border(bottom: BorderSide(color: t.borderSubtle)),
                        ),
                        child: Row(
                          spacing: t.space2,
                          children: [
                            UiIcon(HugeIcons.strokeRoundedInformationCircle, size: 15, color: t.info),
                            Expanded(
                              child: Text(
                                widget.notice!,
                                style: context.uiText.body.copyWith(fontSize: 12.5, color: t.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (strip)
                      UiTabs(
                        key: const ValueKey('ui-chat-strip'),
                        align: UiTabsAlignment.fill,
                        label: widget.title,
                        selectedIndex: widget.panels.indexWhere((p) => p.value == _shown) + 1,
                        onChanged: _pickTab,
                        tabs: [
                          UiTab(label: widget.chatLabel),
                          for (final p in widget.panels) UiTab(label: p.label, badge: p.badge, badgeLabel: p.badgeLabel, busy: p.busy),
                        ],
                      ),
                    Expanded(
                      key: const ValueKey('ui-chat-body'),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          _tabBody(_chatTab, strip ? widget.chatLabel : null, _chatBody(t, safeBottom)),
                          for (final p in widget.panels) _tabBody(p.value, p.label, _panelBody(t, p, safeBottom)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The bubble of [UiChatWidget.preview]: it springs out of the launcher at [corner] and fades away
/// when [leaving], then calls [onGone]. [hidden] (while the launcher is dragged) keeps it for screen
/// readers, so it isn't announced again, and lets it spring out anew afterwards.
class _ChatPreview extends StatefulWidget {
  const _ChatPreview({
    required this.text,
    required this.openLabel,
    required this.closeLabel,
    required this.corner,
    required this.leaving,
    required this.hidden,
    required this.onOpen,
    required this.onClose,
    required this.onHover,
    required this.onFocus,
    required this.onGone,
  });

  final String text;
  final String openLabel;
  final String closeLabel;
  final Alignment corner;
  final bool leaving;
  final bool hidden;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final ValueChanged<bool> onHover;
  final ValueChanged<bool> onFocus;
  final VoidCallback onGone;

  @override
  State<_ChatPreview> createState() => _ChatPreviewState();
}

class _ChatPreviewState extends State<_ChatPreview> with TickerProviderStateMixin {
  late final AnimationController _in = AnimationController(vsync: this);
  late final AnimationController _out = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onGone();
    });
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _in.duration = context.ui.motionSlow;
    _out.duration = context.ui.motionBase;
    if (_started) return;
    _started = true;
    _enter();
  }

  void _enter() {
    if (context.uiAnimate) {
      _in.forward(from: 0);
    } else {
      _in.value = 1;
    }
  }

  @override
  void didUpdateWidget(_ChatPreview old) {
    super.didUpdateWidget(old);
    if (old.hidden && !widget.hidden) _enter();
    if (widget.leaving == old.leaving) return;
    if (!widget.leaving) {
      _out.value = 0;
    } else if (context.uiAnimate) {
      _out.forward(from: 0);
    } else {
      // Not from inside this build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onGone();
      });
    }
  }

  @override
  void dispose() {
    _in.dispose();
    _out.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final theme = context.uiTheme;
    final big = Radius.circular(theme.radius(t.radiusLg));
    final tight = Radius.circular(theme.radius(t.radiusXs));
    Radius at(double x, double y) => widget.corner == Alignment(x, y) ? tight : big;
    final touch = uiTouchPlatform(context);

    final bubble = MouseRegion(
      onEnter: (_) => widget.onHover(true),
      onExit: (_) => widget.onHover(false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: widget.onFocus,
        child: Container(
          key: const ValueKey('ui-chat-preview'),
          decoration: BoxDecoration(
            color: t.surfaceRaised,
            border: Border.all(color: t.border),
            borderRadius: BorderRadius.only(
              topLeft: at(-1, -1),
              topRight: at(1, -1),
              bottomLeft: at(-1, 1),
              bottomRight: at(1, 1),
            ),
            boxShadow: t.shadow2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Flexible(
                // One node, named and live, so it is read out once when it arrives.
                child: MergeSemantics(
                  child: Semantics(
                    liveRegion: true,
                    child: UiInteractive(
                      onTap: widget.onOpen,
                      semanticLabel: widget.openLabel,
                      excludeChildSemantics: true,
                      pressScale: false,
                      minTouchSize: const Size(0, 44),
                      touchAlignment: AlignmentDirectional.centerStart,
                      builder: (context, s) => Container(
                        padding: EdgeInsetsDirectional.fromSTEB(t.space3, t.space3, t.space1, t.space3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.all(big),
                          boxShadow: s.focused ? t.focusRing : null,
                          color: s.focused ? t.surfaceRaised : null,
                        ),
                        child: Text(
                          widget.text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          textDirection: uiTextDirection(widget.text),
                          style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.45, color: t.text),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: touch ? EdgeInsets.zero : EdgeInsetsDirectional.fromSTEB(0, t.space2, t.space2, t.space2),
                child: UiInteractive(
                  onTap: widget.onClose,
                  semanticLabel: widget.closeLabel,
                  minTouchSize: const Size(44, 44),
                  builder: (context, s) => Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: s.hovered ? t.elevatedHover : null,
                      shape: BoxShape.circle,
                      boxShadow: s.focused ? t.focusRing : null,
                    ),
                    child: UiIcon(HugeIcons.strokeRoundedCancel01, size: 16, color: t.icon),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final spring = t.easeSpring;
    return IgnorePointer(
      ignoring: widget.leaving || widget.hidden,
      child: ExcludeSemantics(
        excluding: widget.leaving,
        child: AnimatedBuilder(
          animation: Listenable.merge([_in, _out]),
          child: bubble,
          builder: (context, child) {
            final v = spring.transform(_in.value);
            return Opacity(
              opacity: widget.hidden ? 0 : (v * (1 - _out.value)).clamp(0.0, 1.0),
              alwaysIncludeSemantics: true,
              child: Transform.translate(
                offset: Offset(16 * widget.corner.x * (1 - v), 0),
                child: Transform.scale(scale: 0.6 + 0.4 * v, alignment: widget.corner, child: child),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The message log's controller; its position holds the end, see [_LogPosition].
class _LogController extends ScrollController {
  @override
  ScrollPosition createScrollPosition(ScrollPhysics physics, ScrollContext context, ScrollPosition? oldPosition) =>
      _LogPosition(physics: physics, context: context, oldPosition: oldPosition);
}

/// When a message arrives, or the log changes height (a keyboard opens, the composer grows), while it
/// shows its newest message or is within 48px of it, it goes to the end; scrolled further up it stays
/// put. Done here, not in a [ScrollPhysics]: the "old" metrics physics are given go stale, as a
/// [SingleChildScrollView] lays out only once after a correction.
class _LogPosition extends ScrollPositionWithSingleContext {
  _LogPosition({required super.physics, required super.context, super.oldPosition});

  @override
  bool applyContentDimensions(double minScrollExtent, double maxScrollExtent) {
    // this.maxScrollExtent is still where the end was at the last layout.
    if (hasPixels &&
        hasContentDimensions &&
        maxScrollExtent != this.maxScrollExtent &&
        this.maxScrollExtent - pixels <= 48) {
      correctPixels(maxScrollExtent);
    }
    return super.applyContentDimensions(minScrollExtent, maxScrollExtent);
  }
}

/// The turning arc around a busy launcher: a quarter turn long, one turn every 1.1s. With motion off
/// it is a full, still ring.
class _LauncherRing extends StatefulWidget {
  const _LauncherRing({required this.color});

  final Color color;

  @override
  State<_LauncherRing> createState() => _LauncherRingState();
}

class _LauncherRingState extends State<_LauncherRing> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (context.uiAnimate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
      _controller.value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
        turns: _controller,
        child: CustomPaint(painter: _RingPainter(widget.color, full: !context.uiAnimate)),
      );
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.color, {required this.full});

  final Color color;
  final bool full;

  @override
  void paint(Canvas canvas, Size size) {
    const width = 2.5;
    final rect = (Offset.zero & size).deflate(width / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    if (full) {
      canvas.drawCircle(rect.center, rect.shortestSide / 2, paint);
    } else {
      canvas.drawArc(rect, -3 * math.pi / 4, math.pi / 2, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.color != color || old.full != full;
}

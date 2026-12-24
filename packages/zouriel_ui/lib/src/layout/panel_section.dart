import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../core/icon.dart';
import '../core/interactive.dart';
import '../overlay/tooltip.dart';
import '../theme/theme.dart';

/// How a [UiPanelSection] writes its title.
enum UiTitleCase { upper, sentence }

/// `ui-panel-section`: a compact, collapsible titled group for inspector and settings panels. Unlike
/// an accordion it is built for controls: dense spacing, full-contrast content, and [actions] in the
/// header (an Add button, say).
///
/// The heading is a button announced as expanded or collapsed. A collapsed body is not built. Leave
/// [open] null to let the section keep its own state (starting at [initiallyOpen]), or drive it with
/// [open] + [onOpenChanged].
class UiPanelSection extends StatefulWidget {
  const UiPanelSection({
    super.key,
    required this.title,
    required this.child,
    this.open,
    this.initiallyOpen = true,
    this.onOpenChanged,
    this.collapsible = true,
    this.badge,
    this.actions = const [],
    this.divider = true,
    this.tip,
    this.titleCase = UiTitleCase.upper,
  });

  /// One short explanation behind a ? beside the title, shown on hover, focus and tap, so the panel needs no
  /// paragraph (0.132.0).
  final String? tip;

  /// The title in capitals, or as it is written (0.132.0).
  final UiTitleCase titleCase;

  final String title;
  final Widget child;
  final bool? open;
  final bool initiallyOpen;
  final ValueChanged<bool>? onOpenChanged;

  /// False shows a fixed heading and always shows the body.
  final bool collapsible;

  /// A small count or note after the title.
  final String? badge;

  /// Header controls, after the title.
  final List<Widget> actions;

  /// The line under the section. Turn it off on the last section inside a bordered panel, so the
  /// panel's edge isn't doubled (the web drops it on `:last-child` by itself).
  final bool divider;

  @override
  State<UiPanelSection> createState() => _UiPanelSectionState();
}

class _UiPanelSectionState extends State<UiPanelSection> {
  late bool _open = widget.open ?? widget.initiallyOpen;

  bool get _isOpen => !widget.collapsible || (widget.open ?? _open);

  void _toggle() {
    final next = !(widget.open ?? _open);
    if (widget.open == null) setState(() => _open = next);
    widget.onOpenChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final touch = uiTouchPlatform(context);
    final headH = touch ? uiMinTouchTarget : t.sizeLg;
    final upper = widget.titleCase == UiTitleCase.upper;
    final titleStyle = context.uiText.label.copyWith(fontSize: upper ? 12 : 13, height: 1, letterSpacing: upper ? 12 * 0.04 : 0, color: t.text);

    Widget heading(UiStates s) {
      return AnimatedContainer(
        duration: context.uiAnimate ? t.motionFast : Duration.zero,
        height: headH,
        padding: EdgeInsets.symmetric(horizontal: t.space3),
        decoration: BoxDecoration(color: s.hovered && widget.collapsible ? t.surfaceHover : null),
        // Inset ring: the web uses `inset 0 0 0 2px border-focus`, since the row is full width.
        foregroundDecoration: BoxDecoration(border: s.focused ? Border.all(color: t.borderFocus, width: 2) : null),
        child: Row(spacing: t.space2, children: [
          if (widget.collapsible)
            AnimatedRotation(
              // Points at the title (forward), then down when open; mirrored in RTL.
              turns: _isOpen ? (Directionality.of(context) == TextDirection.rtl ? -0.25 : 0.25) : 0,
              duration: context.uiAnimate ? t.motionFast : Duration.zero,
              curve: t.easeStandard,
              child: UiIcon(HugeIcons.strokeRoundedArrowRight01, size: 12, color: t.textMuted, matchTextDirection: true),
            ),
          Flexible(child: Text(upper ? widget.title.toUpperCase() : widget.title, style: titleStyle, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (widget.badge != null)
            Container(
              padding: EdgeInsets.symmetric(horizontal: t.space1),
              decoration: BoxDecoration(color: t.surfaceSubtle, borderRadius: BorderRadius.circular(t.radiusPill)),
              child: Text(widget.badge!, style: titleStyle.copyWith(fontSize: 11, height: 16 / 11, letterSpacing: 0, color: t.textMuted, fontFeatures: const [FontFeature.tabularFigures()])),
            ),
        ]),
      );
    }

    final head = widget.collapsible
        ? UiInteractive(
            onTap: _toggle,
            padTouchTarget: false,
            pressScale: false,
            semanticLabel: widget.title,
            builder: (context, s) => Semantics(expanded: _isOpen, child: ExcludeSemantics(child: heading(s))),
          )
        : Semantics(header: true, label: widget.title, child: ExcludeSemantics(child: heading(const UiStates())));

    return DecoratedBox(
      decoration: BoxDecoration(border: widget.divider ? Border(bottom: BorderSide(color: t.border)) : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          Expanded(child: head),
          if (widget.tip != null) _Tip(text: widget.tip!, label: uiFormatString(context.uiStrings.aboutTitle, {'title': widget.title})),
          if (widget.actions.isNotEmpty)
            Padding(padding: EdgeInsetsDirectional.only(end: t.space2), child: Row(mainAxisSize: MainAxisSize.min, spacing: t.space1, children: widget.actions)),
        ]),
        if (_isOpen)
          Semantics(
            container: true,
            label: widget.title,
            child: Padding(
              padding: EdgeInsets.fromLTRB(t.space3, 2, t.space3, t.space3),
              child: DefaultTextStyle.merge(style: const TextStyle(height: 1.35), child: widget.child),
            ),
          ),
      ]),
    );
  }
}

/// The ? beside a section's title.
class _Tip extends StatefulWidget {
  const _Tip({required this.text, required this.label});
  final String text, label;

  @override
  State<_Tip> createState() => _TipState();
}

class _TipState extends State<_Tip> {
  bool _focused = false, _hovered = false;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return UiTooltip(
      message: widget.text,
      showOnTap: true,
      child: Semantics(
        button: true,
        label: widget.label,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.help,
          onShowFocusHighlight: (v) => setState(() => _focused = v),
          onShowHoverHighlight: (v) => setState(() => _hovered = v),
          child: UiTouchTarget(
            minSize: uiTouchPlatform(context) ? const Size(uiMinTouchTarget, uiMinTouchTarget) : const Size(24, 24),
            child: Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: uiFocusRing(t, show: _focused)),
              child: UiIcon(HugeIcons.strokeRoundedHelpCircle, size: 14, color: _hovered ? t.text : t.textMuted),
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../core/icon.dart';
import '../core/interactive.dart';
import '../guidance/tour.dart';
import '../overlay/anchored.dart';
import '../theme/theme.dart';
import 'place.dart';
import 'roving.dart';

/// One tool of a [UiToolRail].
@immutable
class UiTool {
  const UiTool({required this.id, required this.label, required this.icon, this.disabled = false, this.group = false, this.shortcut, this.toggle = true, this.anchor});

  final String id;

  /// One short word: it is drawn under the icon.
  final String label;

  /// A hugeicon (`HugeIcons.strokeRounded...`).
  final List<List<dynamic>> icon;
  final bool disabled;

  /// Starts a new group: a divider before it.
  final bool group;

  /// Its key, shown in the More menu ("T").
  final String? shortcut;

  /// False for one that only opens or does something: it has no pressed state.
  final bool toggle;

  /// A guided tour anchor ([UiTourAnchor]).
  final String? anchor;
}

/// What a tool takes along a column and along a row, the gap after it, a group's divider, and the surface's edge each side.
const double _row = 54;
const double _column = 64;
const double _gap = 2;
const double _divider = 9;
const double _edge = 5;

/// `ui-tool-rail` (0.132.0): an editor's tools, each an icon with its name under it, on a small floating surface.
///
/// Give it the height it may use (`Positioned(top:, bottom:)`, an [Expanded]) or, [Axis.horizontal], the width: the surface is only as
/// long as its tools, and lets touches through beside it. Tools that don't fit go under More, after the ones that
/// always live there ([more]). More looks pressed while the tool in use is inside it.
///
/// [value] is the tool in use; the rail never changes it, it reports the press ([onSelect]). Keyboard: one Tab stop,
/// then the arrow keys, Home and End.
class UiToolRail extends StatefulWidget {
  const UiToolRail({
    super.key,
    required this.label,
    required this.tools,
    this.more = const [],
    this.value,
    this.orientation = Axis.vertical,
    this.floating = true,
    this.moreLabel,
    this.onSelect,
  });

  /// Names it for screen readers ("Tools").
  final String label;
  final List<UiTool> tools;

  /// Tools that always live under More.
  final List<UiTool> more;

  /// The tool in use.
  final String? value;
  final Axis orientation;

  /// On a raised surface of its own; false when it lies in one already.
  final bool floating;

  /// The More button's name. [UiStrings.more] when null.
  final String? moreLabel;
  final ValueChanged<UiTool>? onSelect;

  @override
  State<UiToolRail> createState() => _UiToolRailState();
}

class _UiToolRailState extends State<UiToolRail> {
  final OverlayPortalController _menu = OverlayPortalController();
  final FocusNode _moreFocus = FocusNode(debugLabel: 'UiToolRail more');
  final FocusScopeNode _menuFocus = FocusScopeNode(debugLabel: 'UiToolRail menu');

  bool get _horizontal => widget.orientation == Axis.horizontal;
  double get _each => _horizontal ? _column : _row;
  bool _on(UiTool t) => t.toggle && t.id == widget.value;

  @override
  void dispose() {
    _moreFocus.dispose();
    _menuFocus.dispose();
    super.dispose();
  }

  void _open() {
    setState(_menu.show);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && _menu.isShowing) (_menuFocus.traversalDescendants.firstOrNull ?? _menuFocus).requestFocus();
    });
  }

  void _close() {
    if (!mounted || !_menu.isShowing) return;
    final inside = _menuFocus.hasFocus;
    setState(_menu.hide);
    if (inside) _moreFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final t = context.ui;
        final sizes = [for (var i = 0; i < widget.tools.length; i++) _each + (i > 0 && widget.tools[i].group ? _divider : 0)];
        final room = (_horizontal ? c.maxWidth : c.maxHeight) - 2 * _edge;
        final n = room.isFinite ? uiFitCount(sizes, room, _each, gap: _gap, alwaysMore: widget.more.isNotEmpty) : widget.tools.length;
        final visible = widget.tools.sublist(0, n);
        final tucked = [...widget.tools.sublist(n), ...widget.more];
        if (tucked.isEmpty && _menu.isShowing) SchedulerBinding.instance.addPostFrameCallback((_) => _close());
        final moreText = widget.moreLabel ?? context.uiStrings.more;

        Widget surface = Flex(direction: widget.orientation, mainAxisSize: MainAxisSize.min, spacing: _gap, children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0 && visible[i].group)
              Padding(
                padding: _horizontal ? const EdgeInsets.symmetric(horizontal: 3) : const EdgeInsets.symmetric(vertical: 3),
                child: SizedBox(width: _horizontal ? 1 : 32, height: _horizontal ? 32 : 1, child: ColoredBox(color: t.border)),
              ),
            _Tool(
              key: ValueKey(visible[i].id),
              icon: visible[i].icon,
              label: visible[i].label,
              on: _on(visible[i]),
              toggle: visible[i].toggle,
              anchor: visible[i].anchor,
              onTap: visible[i].disabled ? null : () => widget.onSelect?.call(visible[i]),
            ),
          ],
          if (tucked.isNotEmpty)
            UiAnchoredOverlay(
              controller: _menu,
              placement: _horizontal ? UiPlacement.topEnd : UiPlacement.end,
              gap: 8,
              onDismiss: _close,
              panelBuilder: (context, _) => _panel(context, tucked, moreText),
              child: _Tool(
                icon: HugeIcons.strokeRoundedMoreHorizontal,
                label: moreText,
                on: tucked.any(_on),
                toggle: false,
                expanded: _menu.isShowing,
                focusNode: _moreFocus,
                onTap: () => _menu.isShowing ? _close() : _open(),
              ),
            ),
        ]);
        surface = Padding(padding: EdgeInsets.all(widget.floating ? _edge - 1 : _edge), child: surface);
        if (widget.floating) {
          surface = Container(
            decoration: BoxDecoration(
              color: t.surfaceRaised,
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(context.uiTheme.radius(t.radiusLg)),
              boxShadow: t.shadow2,
            ),
            child: surface,
          );
        }
        return Align(
          alignment: Alignment.topCenter,
          widthFactor: 1,
          heightFactor: 1,
          child: Semantics(container: true, explicitChildNodes: true, label: widget.label, child: UiRovingGroup(axis: widget.orientation, child: surface)),
        );
      });

  Widget _panel(BuildContext context, List<UiTool> tools, String label) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    final mq = MediaQuery.sizeOf(context);
    return Semantics(
      container: true,
      explicitChildNodes: true,
      scopesRoute: true,
      namesRoute: true,
      label: label,
      child: FocusScope(
        node: _menuFocus,
        onKeyEvent: (_, e) {
          if (e is! KeyDownEvent) return KeyEventResult.ignored;
          if (e.logicalKey == LogicalKeyboardKey.escape || e.logicalKey == LogicalKeyboardKey.tab) {
            _close();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: 190, maxHeight: math.min(mq.height * 0.7, 480)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: t.surfaceRaised,
              border: Border.all(color: t.border),
              borderRadius: BorderRadius.circular(theme.radius(t.radiusLg)),
              boxShadow: t.shadow2,
            ),
            child: IntrinsicWidth(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(t.space1 + 1),
                child: UiRovingGroup(
                  axis: Axis.vertical,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                    for (var i = 0; i < tools.length; i++) ...[
                      if (i > 0 && tools[i].group) Padding(padding: EdgeInsets.symmetric(vertical: t.space1), child: SizedBox(height: 1, child: ColoredBox(color: t.border))),
                      _item(context, tools[i]),
                    ],
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, UiTool tool) {
    final t = context.ui;
    final on = _on(tool);
    return UiInteractive(
      onTap: tool.disabled
          ? null
          : () {
              _close();
              widget.onSelect?.call(tool);
            },
      enabled: !tool.disabled,
      selected: tool.toggle ? on : null,
      semanticLabel: tool.label,
      excludeChildSemantics: true,
      pressScale: false,
      padTouchTarget: false,
      builder: (context, s) => Opacity(
        opacity: s.disabled ? 0.5 : 1,
        child: Container(
          constraints: BoxConstraints(minHeight: uiTouchPlatform(context) ? uiMinTouchTarget : 36),
          padding: EdgeInsets.symmetric(horizontal: t.space3),
          decoration: BoxDecoration(color: on ? t.selected : s.hovered || s.pressed ? t.elevatedHover : null, borderRadius: _inner(context)),
          foregroundDecoration: s.focused ? BoxDecoration(border: Border.all(color: t.borderFocus, width: 2), borderRadius: _inner(context)) : null,
          child: Row(spacing: t.space3, children: [
            UiIcon(tool.icon, size: 18, color: on ? t.primary : t.icon ?? t.text),
            Expanded(child: Text(tool.label, style: context.uiText.body.copyWith(fontSize: t.fontSizeSm, height: 1.35, color: on ? t.primary : t.text))),
            if (tool.shortcut != null) Text(tool.shortcut!, style: context.uiText.code.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: t.textMuted)),
          ]),
        ),
      ),
    );
  }
}

/// The corners of what lies 4px inside a `radius-lg` surface.
BorderRadius _inner(BuildContext context) {
  final theme = context.uiTheme;
  final t = theme.tokens;
  return BorderRadius.circular(theme.radius(math.max(t.radiusXs, t.radiusLg - t.space1)));
}

class _Tool extends StatelessWidget {
  const _Tool({super.key, required this.icon, required this.label, required this.on, required this.toggle, required this.onTap, this.anchor, this.expanded, this.focusNode});
  final List<List<dynamic>> icon;
  final String label;
  final bool on, toggle;
  final VoidCallback? onTap;
  final String? anchor;
  final bool? expanded;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    Widget tool = UiInteractive(
      onTap: onTap,
      enabled: onTap != null,
      focusNode: focusNode,
      selected: toggle ? on : null,
      semanticLabel: label,
      excludeChildSemantics: true,
      padTouchTarget: false,
      builder: (context, s) {
        final color = on ? t.primary : s.hovered || s.pressed ? t.text : t.textSecondary;
        return Opacity(
          opacity: s.disabled ? 0.5 : 1,
          child: AnimatedContainer(
            duration: context.uiAnimate ? t.motionFast : Duration.zero,
            curve: t.easeStandard,
            width: _column,
            height: _row,
            padding: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(color: on ? t.selected : s.hovered || s.pressed ? t.elevatedHover : t.elevatedHover.withValues(alpha: 0), borderRadius: _inner(context)),
            foregroundDecoration: s.focused ? BoxDecoration(border: Border.all(color: t.borderFocus, width: 2), borderRadius: _inner(context)) : null,
            child: Column(mainAxisAlignment: MainAxisAlignment.center, spacing: 4, children: [
              UiIcon(icon, size: 20, color: on ? t.primary : s.hovered || s.pressed ? t.text : t.icon ?? t.textSecondary),
              // The box doesn't grow with the text size, so neither does the word past a little.
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.15,
                child: Text(label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: context.uiText.body.copyWith(fontSize: 11, height: 14 / 11, fontWeight: FontWeight.w500, color: color)),
              ),
            ]),
          ),
        );
      },
    );
    if (expanded != null) tool = Semantics(expanded: expanded, child: tool);
    return anchor == null ? tool : UiTourAnchor(id: anchor!, child: tool);
  }
}

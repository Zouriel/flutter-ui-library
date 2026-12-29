import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import '../core/interactive.dart';
import '../core/link_scope.dart';
import '../core/on_media.dart';
import '../core/types.dart';
import '../feedback/spinner.dart';
import '../theme/glass_rim.dart';
import '../theme/theme.dart';

/// Where a button sits in a joined row ([UiButtonGroup], [UiSplitButton]): only the outer corners
/// stay rounded. Buttons read it from their context; you rarely need it directly.
class UiButtonJoin extends InheritedWidget {
  const UiButtonJoin({super.key, required this.first, required this.last, required super.child});

  /// Keeps its start corners.
  final bool first;

  /// Keeps its end corners.
  final bool last;

  static UiButtonJoin? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<UiButtonJoin>();

  /// Corners of radius [r], squared where the button meets a neighbour.
  static BorderRadiusGeometry shape(BuildContext context, double r) {
    final j = maybeOf(context);
    if (j == null) return BorderRadius.circular(r);
    final start = Radius.circular(j.first ? r : 0), end = Radius.circular(j.last ? r : 0);
    return BorderRadiusDirectional.horizontal(start: start, end: end);
  }

  @override
  bool updateShouldNotify(UiButtonJoin old) => old.first != first || old.last != last;
}

/// Button styles, the web `UiButtonVariant`.
enum UiButtonVariant { primary, secondary, outline, ghost, link, destructive, brand, accent }

/// The resolved look of a button variant in a given state.
class _Look {
  const _Look({this.fill, this.gradient, required this.fg, this.border, this.shadow = const []});
  final Color? fill;
  final Gradient? gradient;
  final Color fg;
  final Color? border;
  final List<BoxShadow> shadow;
}

/// Ghost and outline buttons sit on the page, so their icons take the theme's icon colour.
bool _neutral(UiButtonVariant v) => v == UiButtonVariant.ghost || v == UiButtonVariant.outline;

_Look _look(UiButtonVariant v, UiTokens t, UiStates s) {
  final hover = s.hovered || s.pressed;
  switch (v) {
    case UiButtonVariant.primary:
      return _Look(fill: s.pressed ? t.primaryActive : hover ? t.primaryHover : t.primary, fg: t.primaryContrast);
    case UiButtonVariant.secondary:
      return _Look(fill: hover ? t.secondaryHover : t.secondary, fg: t.secondaryContrast);
    case UiButtonVariant.destructive:
      return _Look(fill: hover ? t.dangerHover : t.danger, fg: t.dangerContrast);
    case UiButtonVariant.outline:
      return _Look(fill: hover ? t.surfaceHover : null, fg: t.text, border: t.border);
    case UiButtonVariant.ghost:
      return _Look(fill: hover ? t.surfaceHover : null, fg: t.text);
    case UiButtonVariant.link:
      return _Look(fg: hover ? t.primaryHover : t.primary);
    case UiButtonVariant.accent:
      // The theme's accent (maldives: the coral call to action); hover mixes in 12% of its contrast.
      return _Look(fill: hover ? Color.lerp(t.accent, t.accentContrast, 0.12) : t.accent, fg: t.accentContrast);
    case UiButtonVariant.brand:
      final g = t.gradientBrand.toGradient();
      // The label colour a theme pairs with its brand gradient (the liquid themes), else primary-contrast.
      return _Look(gradient: g, fg: t.gradientBrandContrast ?? t.primaryContrast, shadow: t.glowAmber);
  }
}

/// A tier button's look (the web `ui-button [tier]`): the metal's sheen with its contrast label and
/// edge. Hover washes the sheen with 35% of its light stop, pressed with 45% of its base; every colour
/// between the two stops holds AA for the label, so neither state loses it.
_Look _tierLook(UiTier tier, UiTokens t, UiStates s) {
  final spec = tier.gradient(t);
  final wash = s.pressed ? tier.base(t).withValues(alpha: 0.45) : s.hovered ? tier.light(t).withValues(alpha: 0.35) : null;
  final g = wash == null ? spec : UiGradientSpec(angle: spec.angle, colors: [for (final c in spec.colors) Color.alphaBlend(wash, c)], stops: spec.stops);
  return _Look(gradient: g.toGradient(), fg: tier.contrast(t), border: tier.border(t));
}

/// The tier button's focus ring: a 2px gap in the page colour, then 2px of the tier's edge.
List<BoxShadow> uiTierFocusRing(UiTier tier, UiTokens t) => [UiRingShadow(color: tier.border(t), spread: 4), UiRingShadow(color: t.bg, spread: 2)];

/// Platinum's hover sweep: a soft band of the light stop crossing the button once (exported for tests
/// by its key, `ValueKey('ui-tier-sweep')`). Nothing when animations are off.
class _TierSweep extends StatefulWidget {
  const _TierSweep({super.key, required this.active, required this.color});
  final bool active;
  final Color color;
  @override
  State<_TierSweep> createState() => _TierSweepState();
}

class _TierSweepState extends State<_TierSweep> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this);

  @override
  void didUpdateWidget(_TierSweep old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && context.uiAnimate) {
      _c.duration = context.ui.motionSlow * 2;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: ExcludeSemantics(
          child: CustomPaint(painter: _SweepPainter(_c, widget.color)),
        ),
      );
}

class _SweepPainter extends CustomPainter {
  _SweepPainter(this.progress, this.color) : super(repaint: progress);
  final AnimationController progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final v = progress.value;
    if (!progress.isAnimating || v <= 0 || v >= 1) return;
    final c = -0.3 + 1.6 * v;
    double k(double x) => x.clamp(0.0, 1.0);
    final clear = color.withValues(alpha: 0);
    final g = LinearGradient(
      begin: const Alignment(-1, -0.6),
      end: const Alignment(1, 0.6),
      colors: [clear, color.withValues(alpha: 0.85), clear],
      stops: [k(c - 0.18), k(c), k(c + 0.18)],
    );
    final r = Offset.zero & size;
    canvas.drawRect(r, Paint()..shader = g.createShader(r));
  }

  @override
  bool shouldRepaint(_SweepPainter old) => old.color != color || old.progress != progress;
}

/// A count for a button or nav badge (0.44.0, the web `uiBadgeCount`): null for none (0 or less),
/// "9+" past [max], else the number.
String? uiBadgeCount(int n, {int max = 9}) => n <= 0 ? null : (n > max ? '$max+' : '$n');

/// A badge's colour (0.44.0): danger (the default, unread counts) or primary.
enum UiBadgeTone { danger, primary }

/// The count bubble at a button's top-end corner (0.44.0, exported for tests): the bottom nav's
/// badge look, a 16px pill with 11px tabular figures. Not read out itself: the button's name says it.
class UiButtonBadge extends StatelessWidget {
  const UiButtonBadge({super.key, required this.text, this.tone = UiBadgeTone.danger});
  final String text;
  final UiBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final bg = tone == UiBadgeTone.danger ? t.danger : t.primary;
    final fg = tone == UiBadgeTone.danger ? t.dangerContrast : t.primaryContrast;
    return ExcludeSemantics(
      child: Container(
        constraints: const BoxConstraints(minWidth: 16),
        height: 16,
        padding: EdgeInsets.symmetric(horizontal: t.space1),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(t.radiusPill)),
        alignment: Alignment.center,
        child: Text(
          text,
          maxLines: 1,
          textDirection: TextDirection.ltr,
          style: context.uiText.body.copyWith(fontSize: 11, fontWeight: FontWeight.w600, height: 16 / 11, color: fg, fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}

/// [box] with [badge] at its top-end corner, 6px out, unclipped.
Widget _withBadge(Widget box, String? badge, UiBadgeTone tone) => badge == null
    ? box
    : Stack(clipBehavior: Clip.none, children: [
        box,
        PositionedDirectional(top: -6, end: -6, child: UiButtonBadge(text: badge, tone: tone)),
      ]);

/// The accessible name with the badge read after it ("Chat, 2 unread").
String? _badgedName(String? name, String? badge, String? badgeLabel) => badge == null ? name : (name == null ? badgeLabel ?? badge : '$name, ${badgeLabel ?? badge}');

/// What a button with an [href] does (0.87.0): [onPressed] wins; else the href goes to the
/// [UiLinkScope] (a no-op without one). [current] null asks the scope.
({VoidCallback? onTap, bool current}) _linkOf(BuildContext context, String? href, VoidCallback? onPressed, bool? current) {
  if (href == null) return (onTap: onPressed, current: current ?? false);
  final scope = UiLinkScope.maybeOf(context);
  return (onTap: onPressed ?? () => scope?.navigate(href), current: current ?? (scope?.current(href) ?? false));
}

/// `ui-button`: the action primitive.
///
/// Pass a [label] (or any [child]) and optional [icon] / [trailingIcon]. While [loading] it shows a
/// spinner, is announced as busy, and ignores taps. Leave [onPressed] null to disable it.
///
/// [badge] (0.44.0) shows a count bubble at the top-end corner ([uiBadgeCount] gives "9+") in
/// [badgeTone], read after the name: [badgeLabel] when given ("2 unread"), else the badge text.
///
/// [href] (0.87.0, the web `<a class="ui-btn">`) makes it a link: announced as one with that address,
/// and with no [onPressed] a tap hands the href to the [UiLinkScope] above it (nothing happens
/// without one). [current] marks the page that is open: selected semantics, and on ghost and outline
/// buttons the selected background with primary text (link buttons: the text colour, a heavier
/// underline), semibold; null asks [UiLinkScope.isCurrent].
class UiButton extends StatelessWidget {
  const UiButton({
    super.key,
    this.label,
    this.child,
    this.icon,
    this.trailingIcon,
    required this.onPressed,
    this.variant = UiButtonVariant.primary,
    this.size = UiSize.md,
    this.loading = false,
    this.block = false,
    this.glass = false,
    this.radius,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.semanticHint,
    this.minWidth,
    this.padding,
    this.badge,
    this.badgeTone = UiBadgeTone.danger,
    this.badgeLabel,
    this.tier,
    this.href,
    this.current,
  }) : assert(label != null || child != null || (icon != null && semanticLabel != null), 'Give the button a label, a child, or an icon and a semanticLabel.');

  /// Where the button leads (0.87.0): a link to it, followed through [UiLinkScope] when [onPressed] is null.
  final String? href;

  /// The page that is open (0.87.0); null asks [UiLinkScope.isCurrent] about [href].
  final bool? current;

  /// A plan tier's metal (the web `tier`): the tier's sheen, contrast label and edge, its own focus
  /// ring, and for platinum a soft light sweep on hover. Wins over [variant].
  final UiTier? tier;

  /// A count bubble at the top-end corner (0.44.0); null for none.
  final String? badge;
  final UiBadgeTone badgeTone;

  /// What screen readers hear for the badge ("2 unread"); null: the badge text.
  final String? badgeLabel;

  final String? label;
  final Widget? child;
  final Widget? icon;
  final Widget? trailingIcon;
  final VoidCallback? onPressed;
  final UiButtonVariant variant;
  final UiSize size;
  final bool loading;

  /// Full width.
  final bool block;

  /// Frosted, translucent fill (opt-in; buttons are solid by default).
  final bool glass;

  /// Rounded corners; defaults to the library config.
  final bool? radius;
  final FocusNode? focusNode;
  final bool autofocus;
  final String? semanticLabel;

  /// Read after the name (what activating it does), e.g. the hold button's "Press and hold to confirm".
  final String? semanticHint;

  /// Minimum visual width (e.g. 48 so a narrow joined button needs no touch padding sideways).
  final double? minWidth;

  /// Horizontal padding instead of the size's default.
  final double? padding;

  @override
  Widget build(BuildContext context) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    final rounded = radius ?? theme.config.radius;
    final metal = tier;
    final isLink = metal == null && variant == UiButtonVariant.link;
    final isBrand = metal == null && variant == UiButtonVariant.brand;
    final fontSize = switch (size) { UiSize.sm => 13.0, UiSize.md => 14.0, UiSize.lg => 15.0, UiSize.xl => 17.0 };
    final padX = switch (size) { UiSize.sm => t.space3, UiSize.md => t.space4, UiSize.lg => t.space6, UiSize.xl => t.space8 };
    final r = !rounded ? 0.0 : isBrand ? t.radiusPill : size == UiSize.xl ? math.max(t.radiusLg, t.buttonRadius) : t.buttonRadius;
    final shape = UiButtonJoin.shape(context, r);
    final link = _linkOf(context, href, onPressed, current);
    // The page that is open, on a button that sits on the page: the look of a selected item.
    final selectedLook = link.current && metal == null && _neutral(variant);
    final onMedia = metal == null && !selectedLook && !(isLink && link.current) && UiOnMediaScope.active(context) && (variant == UiButtonVariant.ghost || variant == UiButtonVariant.link);

    return UiInteractive(
      onTap: loading ? null : link.onTap,
      enabled: link.onTap != null && !loading,
      button: href == null,
      link: href != null,
      linkUrl: href == null ? null : Uri.tryParse(href!),
      selected: link.current ? true : null,
      focusNode: focusNode,
      autofocus: autofocus,
      semanticLabel: _badgedName(semanticLabel ?? (loading ? '${label ?? ''} (busy)'.trim() : (badge != null ? label : null)), badge, badgeLabel),
      semanticHint: semanticHint,
      // With a badge the name is built here, so the label isn't read twice.
      excludeChildSemantics: badge != null && (semanticLabel != null || label != null || loading),
      builder: (context, s) {
        final normalLook = metal != null
            ? _tierLook(metal, t, s)
            : selectedLook
                ? _Look(fill: t.selected, fg: t.primary, border: variant == UiButtonVariant.outline ? t.border : null)
                : isLink && link.current
                    ? _Look(fg: t.text)
                    : _look(variant, t, s);
        final look = onMedia
            ? _Look(
                fill: variant == UiButtonVariant.ghost && (s.hovered || s.pressed) ? t.mediaOnScrim.withValues(alpha: 0.16) : null,
                fg: variant == UiButtonVariant.link && (s.hovered || s.pressed) ? t.mediaOnScrim.withValues(alpha: 0.82) : t.mediaOnScrim,
              )
            : normalLook;
        final mediaShadow = onMedia ? [Shadow(color: t.mediaScrim.withValues(alpha: 0.55), offset: const Offset(0, 1), blurRadius: 4)] : const <Shadow>[];
        final style = theme.typography.body.copyWith(
          fontSize: fontSize,
          fontWeight: isBrand || metal != null || size == UiSize.xl || link.current ? FontWeight.w600 : FontWeight.w500,
          letterSpacing: t.trackingTight * fontSize,
          height: 1.2,
          color: look.fg,
          decoration: isLink ? TextDecoration.underline : TextDecoration.none,
          decorationColor: look.fg,
          decorationThickness: isLink && link.current ? 2 : null,
          shadows: mediaShadow,
        );
        final iconSize = switch (size) { UiSize.sm => 14.0, UiSize.md => 16.0, UiSize.lg => 18.0, UiSize.xl => 22.0 };
        final content = <Widget>[
          if (loading) UiSpinner(size: fontSize, color: look.fg, decorative: true),
          if (!loading) ?icon,
          if (child != null) Flexible(child: child!) else if (label != null) Flexible(child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis)),
          ?trailingIcon,
        ];
        final row = IconTheme.merge(
          // Icons follow the label on filled and link buttons; ghost and outline ones take the theme's
          // icon colour (the web's --ui-color-icon).
          data: IconThemeData(color: onMedia ? look.fg : metal == null && _neutral(variant) ? (t.icon ?? look.fg) : look.fg, size: iconSize, shadows: mediaShadow),
          child: DefaultTextStyle(
            style: style,
            child: Row(
              mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: size == UiSize.xl ? t.space3 : t.space2,
              children: content,
            ),
          ),
        );

        final shadows = [...look.shadow, if (s.focused) ...(metal != null ? uiTierFocusRing(metal, t) : t.focusRing)];
        final sweep = metal == UiTier.platinum;
        final brandWash = isBrand && (s.hovered || s.pressed);
        Widget box = AnimatedContainer(
          duration: context.uiAnimate ? t.motionBase : Duration.zero,
          curve: t.easeStandard,
          constraints: BoxConstraints(minHeight: isLink ? 24 : size.height(t), minWidth: isLink ? 24 : minWidth ?? 0),
          height: isLink ? null : size.height(t),
          padding: EdgeInsets.symmetric(horizontal: isLink ? 0 : padding ?? padX),
          decoration: BoxDecoration(
            // As on the web, where every variant's background rule follows .ui-btn.glass: glass keeps the
            // variant's own fill (a glass tint under a filled variant's label lost it) and adds the blur
            // and, on outline buttons, the glass edge.
            color: look.fill,
            gradient: look.gradient,
            borderRadius: shape,
            border: isBrand || isLink
                ? null
                : Border.all(color: glass && metal == null && variant == UiButtonVariant.outline ? t.glassBorder : (look.border ?? (look.fill == null && variant == UiButtonVariant.ghost ? const Color(0x00000000) : look.fill ?? t.border))),
            boxShadow: shadows,
          ),
          foregroundDecoration: brandWash
              ? BoxDecoration(color: (t.gradientBrandContrast ?? t.primaryContrast).withValues(alpha: 0.12), borderRadius: shape)
              : null,
          clipBehavior: sweep ? Clip.antiAlias : Clip.none,
          child: sweep
              ? Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: [
                  Positioned(
                    left: -(padding ?? padX),
                    right: -(padding ?? padX),
                    top: 0,
                    bottom: 0,
                    child: _TierSweep(key: const ValueKey('ui-tier-sweep'), active: s.hovered && !s.disabled, color: metal!.light(t)),
                  ),
                  Center(widthFactor: 1, heightFactor: 1, child: row),
                ])
              : Center(widthFactor: 1, heightFactor: 1, child: row),
        );
        if (glass && metal == null && !isBrand && !isLink) {
          box = UiGlassRim(borderRadius: shape, child: box);
          box = ClipRRect(
            borderRadius: shape,
            child: BackdropFilter(filter: ImageFilter.blur(sigmaX: t.glassBlur / 2, sigmaY: t.glassBlur / 2), child: box),
          );
        }
        return AnimatedOpacity(
          opacity: s.disabled && !loading ? 0.5 : 1,
          duration: t.motionBase,
          child: block ? SizedBox(width: double.infinity, child: _withBadge(box, badge, badgeTone)) : _withBadge(box, badge, badgeTone),
        );
      },
    );
  }
}

/// `ui-icon-button`: a square, icon-only action. [label] is required: it is the accessible name
/// (and the tooltip on platforms with hover). [badge] (0.44.0) as on [UiButton]: a count bubble at
/// the top-end corner, read after the label ("Chat, 2 unread"). [href] (0.87.0) as on [UiButton]: a
/// link, followed through [UiLinkScope] when [onPressed] is null; [current] marks the page that is
/// open (selected semantics; ghost, outline and link: the selected background).
class UiIconButton extends StatelessWidget {
  const UiIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.variant = UiButtonVariant.ghost,
    this.size = UiSize.md,
    this.round = false,
    this.glass = false,
    this.radius,
    this.focusNode,
    this.iconColor,
    this.badge,
    this.badgeTone = UiBadgeTone.danger,
    this.badgeLabel,
    this.href,
    this.current,
  });

  /// A count bubble at the top-end corner (0.44.0); null for none.
  final String? badge;
  final UiBadgeTone badgeTone;

  /// What screen readers hear for the badge ("2 unread"); null: the badge text.
  final String? badgeLabel;

  /// Where the button leads (0.87.0): a link to it, followed through [UiLinkScope] when [onPressed] is null.
  final String? href;

  /// The page that is open (0.87.0); null asks [UiLinkScope.isCurrent] about [href].
  final bool? current;

  final Widget icon;

  /// Icon colour override (e.g. muted for a close button); defaults to the variant's text colour.
  final Color? iconColor;
  final String label;
  final VoidCallback? onPressed;
  final UiButtonVariant variant;
  final UiSize size;
  final bool round;
  final bool glass;
  final bool? radius;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = context.uiTheme;
    final t = theme.tokens;
    final rounded = radius ?? theme.config.radius;
    final dim = size.height(t);
    final r = round ? t.radiusPill : rounded ? t.buttonRadius : 0.0;
    final shape = UiButtonJoin.shape(context, r);
    final iconSize = switch (size) { UiSize.sm => 14.0, UiSize.md => 16.0, UiSize.lg => 18.0, UiSize.xl => 24.0 };
    final link = _linkOf(context, href, onPressed, current);
    final onTap = link.onTap;
    final onMedia = UiOnMediaScope.active(context) && (variant == UiButtonVariant.ghost || variant == UiButtonVariant.link);
    return UiInteractive(
      onTap: onTap,
      enabled: onTap != null,
      selected: link.current ? true : null,
      button: href == null,
      link: href != null,
      linkUrl: href == null ? null : Uri.tryParse(href!),
      focusNode: focusNode,
      semanticLabel: _badgedName(label, badge, badgeLabel),
      excludeChildSemantics: true,
      builder: (context, s) {
        // Link has no fill of its own as an icon button; it behaves like ghost.
        final v = variant == UiButtonVariant.link ? UiButtonVariant.ghost : variant;
        final selectedLook = link.current && _neutral(v);
        final normalLook = selectedLook ? _Look(fill: t.selected, fg: t.primary) : _look(v, t, s);
        final look = onMedia && !selectedLook
            ? _Look(fill: s.hovered || s.pressed ? t.mediaOnScrim.withValues(alpha: 0.16) : null, fg: t.mediaOnScrim)
            : normalLook;
        final mediaShadow = onMedia ? [Shadow(color: t.mediaScrim.withValues(alpha: 0.55), offset: const Offset(0, 1), blurRadius: 4)] : const <Shadow>[];
        final transparentBorder = v == UiButtonVariant.ghost || look.fill != null && v != UiButtonVariant.outline;
        return _withBadge(AnimatedOpacity(
          opacity: s.disabled ? 0.5 : 1,
          duration: t.motionBase,
          child: UiGlassRim(
            enabled: glass,
            borderRadius: shape,
            child: AnimatedContainer(
            duration: context.uiAnimate ? t.motionBase : Duration.zero,
            curve: t.easeStandard,
            width: dim,
            height: dim,
            decoration: BoxDecoration(
              // Glass keeps the variant's fill, as on the web (see UiButton).
              color: look.fill ?? (v == UiButtonVariant.outline || v == UiButtonVariant.ghost ? null : t.surface),
              gradient: look.gradient,
              borderRadius: shape,
              border: Border.all(color: glass && v == UiButtonVariant.outline ? t.glassBorder : transparentBorder ? const Color(0x00000000) : t.border),
              boxShadow: s.focused ? t.focusRing : const [],
            ),
            foregroundDecoration: v == UiButtonVariant.brand && (s.hovered || s.pressed)
                ? BoxDecoration(color: (t.gradientBrandContrast ?? t.primaryContrast).withValues(alpha: 0.12), borderRadius: shape)
                : null,
            child: Center(child: IconTheme.merge(data: IconThemeData(color: iconColor != null ? (s.hovered || s.pressed ? look.fg : iconColor!) : onMedia ? look.fg : _neutral(v) ? (t.icon ?? look.fg) : look.fg, size: iconSize, shadows: mediaShadow), child: icon)),
          ),
          ),
        ), badge, badgeTone);
      },
    );
  }
}

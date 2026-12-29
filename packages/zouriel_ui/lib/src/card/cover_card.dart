import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../badge/badge.dart';
import '../core/interactive.dart';
import '../core/link_scope.dart';
import '../core/types.dart';
import '../media/poster_grid.dart' show uiPosterFallback;
import '../theme/theme.dart';
import 'card.dart';

/// `ui-cover-card` (0.149.0): an upright cover with words under it (a story, a book, a print). The
/// cover and title are one link and the creator a second; [coverAction] sits on the cover's top end
/// and never opens the card.
///
/// A tap follows [href] through [UiLinkScope], as the web's router integration does; [onActivate]
/// is called instead when there is no [href] (or no scope to follow it). The creator's link follows
/// [creatorHref]. [target] is the web's and means nothing here.
class UiCoverCard extends StatelessWidget {
  const UiCoverCard({
    super.key,
    required this.title,
    this.src,
    this.image,
    this.alt = '',
    this.href,
    this.target,
    this.ratio = 2 / 3,
    this.creator,
    this.creatorHref,
    this.creatorAvatar,
    this.meta = const [],
    this.badge,
    this.badgeTone,
    this.progress,
    this.colors,
    this.loading = false,
    this.coverAction,
    this.onActivate,
  });

  final String title;

  /// The cover picture's address.
  final String? src;

  /// The cover picture as a provider (an asset, a file); wins over [src].
  final ImageProvider? image;
  final String alt;
  final String? href;
  final String? target;

  /// The cover's width over its height.
  final double ratio;
  final String? creator;
  final String? creatorHref;
  final String? creatorAvatar;

  /// Short facts, joined by a dot ("12 chapters · 3.4K reads").
  final List<String> meta;

  /// A word on the cover ("New").
  final String? badge;

  /// The badge's tone; null is the dark pill made for pictures (the web `media`).
  final UiStatus? badgeTone;

  /// 0 to 100: a thin bar at the cover's foot; null for none.
  final double? progress;

  /// The gradient when there is no picture, or it fails to load.
  final List<Color>? colors;

  /// A skeleton in the card's shape.
  final bool loading;

  /// A small control on the cover (a like or menu button): the web `[cover-action]`.
  final Widget? coverAction;
  final VoidCallback? onActivate;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final text = context.uiText;
    final r = context.uiTheme.radius(t.radiusLg);
    if (loading) {
      return Semantics(
        label: context.uiStrings.loading,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
          AspectRatio(aspectRatio: ratio, child: ClipRRect(borderRadius: BorderRadius.circular(r), child: const UiSkeleton(width: double.infinity, height: double.infinity))),
          const FractionallySizedBox(widthFactor: 0.85, child: UiSkeleton(shape: UiSkeletonShape.text)),
          const FractionallySizedBox(widthFactor: 0.55, child: UiSkeleton(shape: UiSkeletonShape.text)),
        ]),
      );
    }

    final scope = UiLinkScope.maybeOf(context);
    final url = href;
    final VoidCallback? open = url != null && scope != null ? () => scope.navigate(url) : onActivate;
    final done = progress?.clamp(0, 100).toDouble();
    final provider = image ?? (src == null || src!.isEmpty ? null : NetworkImage(src!));
    final fallback = DecoratedBox(decoration: BoxDecoration(gradient: uiPosterFallback(context, colors)), child: const SizedBox.expand());

    Widget cover(UiStates s) => AnimatedContainer(
          duration: context.uiAnimate ? t.motionFast : Duration.zero,
          curve: t.easeStandard,
          transform: Matrix4.translationValues(0, s.hovered && context.uiAnimate ? -3 : 0, 0),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(r), boxShadow: s.focused ? t.focusRing : (s.hovered ? t.shadow2 : t.shadow1)),
          child: AspectRatio(
            aspectRatio: ratio,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(r),
              child: Stack(fit: StackFit.expand, children: [
                fallback,
                if (provider != null)
                  Image(
                    image: provider,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    semanticLabel: alt.isEmpty ? null : alt,
                    excludeFromSemantics: alt.isEmpty,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                if (badge != null)
                  PositionedDirectional(
                    top: t.space2,
                    start: t.space2,
                    child: badgeTone == null ? UiBadge.media(label: badge) : UiBadge(label: badge, tone: badgeTone!),
                  ),
                if (done != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 4,
                    child: Semantics(
                      label: uiFormatString(context.uiStrings.coverProgress, {'n': done.round()}),
                      child: ColoredBox(
                        color: t.mediaScrim.withValues(alpha: 0.55),
                        child: FractionallySizedBox(alignment: AlignmentDirectional.centerStart, widthFactor: done / 100, child: ColoredBox(color: t.accent)),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        );

    final main = UiInteractive(
      onTap: open,
      button: url == null && open != null,
      link: url != null,
      linkUrl: url == null ? null : Uri.tryParse(url),
      padTouchTarget: false,
      pressScale: false,
      builder: (context, s) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
        cover(s),
        Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.body.copyWith(fontWeight: FontWeight.w600, height: 1.3)),
      ]),
    );

    final creatorRow = creator == null
        ? null
        : Row(mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
            if (creatorAvatar != null) ExcludeSemantics(child: UiAvatar(size: UiSize.sm, image: NetworkImage(creatorAvatar!), name: creator)),
            Flexible(child: Text(creator!, maxLines: 1, overflow: TextOverflow.ellipsis, style: text.caption)),
          ]);
    final creatorUrl = creatorHref;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
      Stack(children: [
        main,
        if (coverAction != null) PositionedDirectional(top: t.space1, end: t.space1, child: coverAction!),
      ]),
      if (creatorRow != null)
        creatorUrl == null
            ? creatorRow
            : UiInteractive(
                onTap: scope == null ? null : () => scope.navigate(creatorUrl),
                button: false,
                link: true,
                linkUrl: Uri.tryParse(creatorUrl),
                pressScale: false,
                touchAlignment: AlignmentDirectional.centerStart,
                builder: (context, s) => DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(t.radiusXs), boxShadow: s.focused ? t.focusRing : null),
                  child: creatorRow,
                ),
              ),
      if (meta.isNotEmpty) Text(meta.join(' · '), style: text.caption),
    ]);
  }
}

/// `ui-cover-grid` (0.149.0): [UiCoverCard]s in columns at least [min] wide, and never fewer than
/// two, so a phone shows two. [gap] is a spacing step (1, 2, 3, 4, 6, 8 or 12) as on the web.
class UiCoverGrid extends StatelessWidget {
  const UiCoverGrid({super.key, required this.children, this.min = 160, this.gap = 4});

  final List<Widget> children;
  final double min;
  final int gap;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final space = switch (gap) { 1 => t.space1, 2 => t.space2, 3 => t.space3, 6 => t.space6, 8 => t.space8, 12 => t.space12, _ => t.space4 };
    return LayoutBuilder(builder: (context, c) {
      final columns = math.max(2, ((c.maxWidth + space) / (min + space)).floor());
      // Floored, so rounding never pushes the last card of a row onto the next.
      final width = ((c.maxWidth - space * (columns - 1)) / columns * 100).floorToDouble() / 100;
      return Wrap(spacing: space, runSpacing: space, children: [for (final child in children) SizedBox(width: width, child: child)]);
    });
  }
}

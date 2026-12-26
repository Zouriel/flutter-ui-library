import 'package:flutter/widgets.dart';

import '../badge/badge.dart';
import '../core/interactive.dart';
import '../core/types.dart';
import '../media/poster_grid.dart' show UiScrim;
import '../media/reposition.dart';
import '../theme/theme.dart';
import 'card.dart';

/// The web's `--ui-space-5`, which the Flutter tokens don't carry.
const double _space5 = 20;

/// How tall a [UiPhotoCard] is. [wide] is one big card across the page: 3:2, and 21:9 (at most 400 high) from 640
/// of its own width. [tall] is a 4:5 portrait card, at least 360 high.
enum UiPhotoCardSize { sm, md, lg, xl, tall, wide }

/// [overlay]: the words on the photo under a scrim. [stacked]: the photo on top of a bordered card, the words under it.
enum UiPhotoCardLayout { overlay, stacked }

/// `ui-photo-card`: a card that is a photo, with a title, a line and an optional [badge] in white at the bottom and
/// an optional [kicker] at the top. The whole card is one target, named by its own words ([semanticLabel] replaces
/// them). The picture is decorative unless [alt] is given; [position] is the focal point its crop keeps.
///
/// [UiPhotoCardSize.wide] (0.140.0) is made for one finished thing on a page, such as a photographer's gallery above
/// the guests' photos: it grows with its text, its scrim starts above the words so they read on any photo, and
/// without a picture (or when it fails) it is a low band in the primary colour. [pending] draws a shimmer in the
/// card's shape, read out as [pendingLabel], with nothing to press.
///
/// ```dart
/// UiPhotoCard(size: UiPhotoCardSize.wide, image: NetworkImage(cover), title: 'Our wedding',
///   description: 'by Studio Reef · 312 photos', badge: 'Not shown to guests', onTap: open)
/// ```
class UiPhotoCard extends StatefulWidget {
  const UiPhotoCard({
    super.key,
    required this.title,
    this.description,
    this.kicker,
    this.image,
    this.alt,
    this.position = const UiRepositionPosition(),
    this.size = UiPhotoCardSize.md,
    this.layout = UiPhotoCardLayout.overlay,
    this.linkLabel,
    this.badge,
    this.badgeTone = UiStatus.neutral,
    this.semanticLabel,
    this.pending = false,
    this.pendingLabel = 'Loading',
    this.onTap,
    this.link = false,
    this.child,
  });

  final String title;
  final String? description;

  /// A small line at the top.
  final String? kicker;

  /// The picture (the web's `src`). While it loads the card keeps its shape.
  final ImageProvider? image;

  /// What the picture shows, when it says more than the title; null marks it decorative.
  final String? alt;
  final UiRepositionPosition position;
  final UiPhotoCardSize size;
  final UiPhotoCardLayout layout;

  /// Stacked only: the words of the link line at the bottom.
  final String? linkLabel;

  /// A short state beside the description, e.g. 'Not shown to guests'.
  final String? badge;
  final UiStatus badgeTone;

  /// The accessible name, instead of the card's own words: include them.
  final String? semanticLabel;
  final bool pending;
  final String pendingLabel;

  /// What the card does (the web's `href` or `(activate)`). Null: the card is only a picture.
  final VoidCallback? onTap;

  /// Announce it as a link instead of a button.
  final bool link;

  /// Something more under the description (the web's projected content). It takes no taps of its own.
  final Widget? child;

  @override
  State<UiPhotoCard> createState() => _UiPhotoCardState();
}

class _UiPhotoCardState extends State<UiPhotoCard> {
  /// The picture that failed; another one is tried afresh.
  ImageProvider? _failed;

  bool get _wide => widget.size == UiPhotoCardSize.wide && widget.layout == UiPhotoCardLayout.overlay;
  bool get _hasPhoto => widget.image != null && widget.image != _failed;

  @override
  Widget build(BuildContext context) {
    if (_wide) return LayoutBuilder(builder: (context, box) => _card(context, box.maxWidth));
    return _card(context, 0);
  }

  Widget _card(BuildContext context, double width) {
    final t = context.ui;
    final roomy = _wide ? width >= 640 : MediaQuery.sizeOf(context).width >= 768;
    final radius = BorderRadius.circular(t.radiusLg);
    final height = switch (widget.size) {
      UiPhotoCardSize.sm => roomy ? 260.0 : 160.0,
      UiPhotoCardSize.md => roomy ? 240.0 : 180.0,
      UiPhotoCardSize.lg => roomy ? 300.0 : 240.0,
      UiPhotoCardSize.xl => roomy ? 340.0 : 210.0,
      UiPhotoCardSize.tall => 360.0,
      UiPhotoCardSize.wide => !width.isFinite ? 240.0 : (roomy ? (width * 9 / 21).clamp(0.0, 400.0) : width * 2 / 3),
    };

    if (widget.pending) {
      return Semantics(
        container: true,
        liveRegion: true,
        label: widget.pendingLabel,
        child: SizedBox(
          width: double.infinity,
          height: widget.layout == UiPhotoCardLayout.stacked ? 260 : height,
          child: ClipRRect(borderRadius: radius, child: UiSkeleton(height: height)),
        ),
      );
    }

    Widget face(UiStates s) {
      final card = widget.layout == UiPhotoCardLayout.stacked ? _stacked(context, s, radius, roomy) : _overlay(context, s, radius, roomy, height);
      return DecoratedBox(
        decoration: BoxDecoration(borderRadius: radius, boxShadow: s.focused ? t.focusRing : null),
        child: card,
      );
    }

    if (widget.onTap == null) return MergeSemantics(child: Semantics(label: widget.semanticLabel, excludeSemantics: widget.semanticLabel != null, child: face(const UiStates())));
    return UiInteractive(
      onTap: widget.onTap,
      button: !widget.link,
      link: widget.link,
      semanticLabel: widget.semanticLabel,
      excludeChildSemantics: widget.semanticLabel != null,
      padTouchTarget: false,
      builder: (context, s) => face(s),
    );
  }

  Widget _photo(BuildContext context, UiStates s) {
    final t = context.ui;
    final image = widget.image!;
    final picture = Image(
      image: image,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      alignment: widget.position.alignment,
      gaplessPlayback: true,
      semanticLabel: widget.alt,
      excludeFromSemantics: widget.alt == null,
      errorBuilder: (context, error, stack) {
        if (_failed != image) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && widget.image == image) setState(() => _failed = image);
          });
          WidgetsBinding.instance.ensureVisualUpdate();
        }
        return const SizedBox.shrink();
      },
    );
    return AnimatedScale(
      scale: s.hovered && context.uiAnimate ? 1.03 : 1,
      duration: context.uiAnimate ? const Duration(milliseconds: 600) : Duration.zero,
      curve: t.easeStandard,
      child: picture,
    );
  }

  Widget _overlay(BuildContext context, UiStates s, BorderRadius radius, bool roomy, double height) {
    final t = context.ui;
    final bare = _wide && !_hasPhoto;
    final ink = bare ? t.primaryContrast : t.mediaOnScrim;
    final text = context.uiText;
    final big = widget.size == UiPhotoCardSize.xl || widget.size == UiPhotoCardSize.lg;
    final titleStyle = _wide
        ? (roomy ? text.h2 : text.h3)
        : text.h3.copyWith(fontSize: roomy && big ? text.h2.fontSize : roomy && widget.size == UiPhotoCardSize.tall ? text.h3.fontSize : t.fontSizeLg, height: 1.15);
    final soft = _wide ? ink : ink.withValues(alpha: 0.86);
    final sm = text.body.copyWith(fontSize: t.fontSizeSm, height: 1.45);

    final words = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: _wide ? t.space1 : 2, children: [
      Text(
        widget.title,
        key: const ValueKey('ui-photo-card-title'),
        maxLines: _wide ? 2 : null,
        overflow: _wide ? TextOverflow.ellipsis : null,
        style: titleStyle.copyWith(
          color: ink,
          fontWeight: FontWeight.w500,
          decoration: s.hovered ? TextDecoration.underline : null,
          decorationColor: ink,
        ),
      ),
      ?_line(sm.copyWith(color: soft)),
      ?widget.child,
    ]);
    final side = _wide ? (roomy ? t.space6 : t.space4) : (roomy ? t.space6 : _space5);
    final edge = _wide ? (roomy ? _space5 : t.space4) : (roomy ? _space5 : t.space4);

    Widget bottom = Padding(padding: EdgeInsets.fromLTRB(side, _wide ? t.space8 : 0, side, edge), child: words);
    // The scrim belongs to the words: 60% before the first line, so white reads on a white photo however long they run.
    if (_wide && !bare) {
      bottom = UiScrim(compact: true, child: Padding(padding: EdgeInsets.fromLTRB(side - t.space2, 0, side - t.space2, edge - t.space2), child: words));
    }
    final kicker = widget.kicker == null
        ? null
        : Padding(
            padding: EdgeInsets.fromLTRB(side, edge, side, _wide ? t.space8 : t.space2),
            child: Text(widget.kicker!, style: sm.copyWith(fontWeight: FontWeight.w600, height: 1.2, color: _wide ? ink : ink.withValues(alpha: 0.88))),
          );
    final top = _wide && !bare && kicker != null
        ? DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [t.mediaScrim.withValues(alpha: 0), t.mediaScrim.withValues(alpha: 0.6)], stops: const [0, 0.55])), child: kicker)
        : kicker;

    Widget copy(double min) => ConstrainedBox(
          constraints: BoxConstraints(minHeight: min),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [top ?? const SizedBox.shrink(), bottom],
          ),
        );

    return ClipRRect(
      borderRadius: radius,
      // Passthrough: a card made taller by its row (UiPhotoGrid) keeps its kicker at the top.
      child: Stack(alignment: Alignment.bottomCenter, fit: StackFit.passthrough, children: [
        Positioned.fill(child: DecoratedBox(decoration: bare ? BoxDecoration(color: t.primary) : BoxDecoration(gradient: t.gradientHero.toGradient()))),
        if (_hasPhoto) Positioned.fill(child: _photo(context, s)),
        if (!_wide)
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [t.mediaScrim.withValues(alpha: 0), t.mediaScrim.withValues(alpha: 0.78)],
                  stops: const [0.3, 1],
                ),
              ),
            ),
          ),
        if (widget.size == UiPhotoCardSize.tall)
          LayoutBuilder(builder: (context, box) => copy(box.maxWidth.isFinite ? (box.maxWidth * 5 / 4).clamp(height, double.infinity) : height))
        else
          copy(bare ? 128 : height),
      ]),
    );
  }

  Widget? _line(TextStyle style) {
    final t = context.ui;
    if (widget.description == null && widget.badge == null) return null;
    return Wrap(spacing: t.space3, runSpacing: t.space1, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (widget.description != null) Text(widget.description!, style: style),
      if (widget.badge != null) UiBadge(label: widget.badge, tone: widget.badgeTone),
    ]);
  }

  Widget _stacked(BuildContext context, UiStates s, BorderRadius radius, bool roomy) {
    final t = context.ui;
    final text = context.uiText;
    final sm = text.body.copyWith(fontSize: t.fontSizeSm, height: 1.45, color: t.textMuted);
    final edge = roomy ? _space5 : t.space4;
    return Container(
      decoration: BoxDecoration(color: t.surface, borderRadius: radius, border: Border.all(color: t.border)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular((t.radiusLg - 1).clamp(0, double.infinity)),
        // The link lines meet at the bottom across a row of cards.
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            if (widget.image != null) AspectRatio(aspectRatio: 16 / 10, child: ClipRect(child: ColoredBox(color: t.surfaceSubtle, child: _hasPhoto ? _photo(context, s) : null))),
            Padding(
              padding: EdgeInsets.fromLTRB(edge, t.space4, edge, widget.linkLabel == null ? edge : t.space1),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
                if (widget.kicker != null) Text(widget.kicker!, style: sm.copyWith(fontWeight: FontWeight.w600, height: 1.2)),
                Text(widget.title, key: const ValueKey('ui-photo-card-title'), style: text.h3.copyWith(fontSize: t.fontSizeLg, height: 1.15, fontWeight: FontWeight.w500)),
                ?_line(sm),
                ?widget.child,
              ]),
            ),
          ]),
          if (widget.linkLabel != null)
            Padding(
              padding: EdgeInsets.fromLTRB(edge, t.space3, edge, edge),
              child: Text(widget.linkLabel!, style: sm.copyWith(fontWeight: FontWeight.w600, color: t.primary, decoration: s.hovered ? TextDecoration.underline : null, decorationColor: t.primary)),
            ),
        ]),
      ),
    );
  }
}

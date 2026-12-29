import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../badge/badge.dart';
import '../button/button.dart';
import '../card/card.dart';
import '../core/icon.dart';
import '../core/interactive.dart';
import '../core/link_scope.dart';
import '../core/types.dart';
import '../forms/text/inputs.dart';
import '../media/like.dart' show UiHeartPainter;
import '../overlay/menu.dart';
import '../theme/theme.dart';

/// Something the menu on a comment offers ("Edit", "Delete", "Report").
@immutable
class UiCommentAction {
  const UiCommentAction({required this.id, required this.label, this.danger = false});

  final String id;
  final String label;
  final bool danger;
}

/// One comment (the web `UiComment`). [time] arrives formatted ("2h").
@immutable
class UiComment {
  const UiComment({
    required this.id,
    required this.author,
    required this.text,
    required this.time,
    this.authorHref,
    this.avatar,
    this.likes = 0,
    this.liked = false,
    this.mine = false,
    this.badge,
    this.actions = const [],
    this.replies = const [],
    this.moreReplies = 0,
  });

  final String id;
  final String author;
  final String? authorHref;

  /// The author's picture, by address.
  final String? avatar;

  /// Plain text; line breaks are kept.
  final String text;
  final String time;
  final int likes;
  final bool liked;
  final bool mine;

  /// A short word beside the name ("Author").
  final String? badge;
  final List<UiCommentAction> actions;

  /// One level of replies; replies of a reply are not shown.
  final List<UiComment> replies;

  /// Replies not loaded yet: a button asks for them.
  final int moreReplies;
}

/// Who is writing (the web `me`).
@immutable
class UiCommentUser {
  const UiCommentUser({required this.name, this.avatar});

  final String name;
  final String? avatar;
}

/// What a box sends: the words, and the top-level comment answered (null: a new comment).
@immutable
class UiCommentPost {
  const UiCommentPost(this.text, [this.replyTo]);

  final String text;
  final String? replyTo;

  @override
  bool operator ==(Object other) => other is UiCommentPost && other.text == text && other.replyTo == replyTo;

  @override
  int get hashCode => Object.hash(text, replyTo);

  @override
  String toString() => 'UiCommentPost($text, replyTo: $replyTo)';
}

/// The box's key for a new comment (ids are never empty).
const String _new = '';

/// `ui-comment-thread` (0.149.0): comments with one level of replies, and a box to write one. The app
/// owns the data: [onPost] asks it to save, and [UiCommentThreadState.clear] (through a
/// `GlobalKey<UiCommentThreadState>`) empties that box once it has, so the words are never lost on a
/// failure; [busy] holds the button meanwhile. With [canWrite] false the box and Reply give way to
/// [signedOut] (the web `[thread-signed-out]`). Ctrl or Cmd + Enter posts.
class UiCommentThread extends StatefulWidget {
  const UiCommentThread({
    super.key,
    this.comments = const [],
    this.canWrite = true,
    this.me,
    this.maxLength = 1000,
    this.placeholder,
    this.busy = false,
    this.loading = false,
    this.hasMore = false,
    this.emptyText,
    this.signedOut,
    this.onPost,
    this.onLike,
    this.onAction,
    this.onMore,
    this.onMoreReplies,
  });

  final List<UiComment> comments;
  final bool canWrite;
  final UiCommentUser? me;
  final int maxLength;
  final String? placeholder;

  /// A post is being saved: its button spins.
  final bool busy;
  final bool loading;
  final bool hasMore;
  final String? emptyText;
  final Widget? signedOut;
  final ValueChanged<UiCommentPost>? onPost;
  final ValueChanged<String>? onLike;

  /// A menu choice: the comment's id and the action's.
  final void Function(String id, String action)? onAction;
  final VoidCallback? onMore;
  final ValueChanged<String>? onMoreReplies;

  @override
  State<UiCommentThread> createState() => UiCommentThreadState();
}

class UiCommentThreadState extends State<UiCommentThread> {
  final Map<String, TextEditingController> _drafts = {};
  final Map<String, FocusNode> _focus = {};
  String? _replyingTo;
  String _posted = _new;

  TextEditingController _draft(String key) => _drafts.putIfAbsent(key, TextEditingController.new);
  FocusNode _node(String key) => _focus.putIfAbsent(key, FocusNode.new);

  @override
  void dispose() {
    for (final c in _drafts.values) {
      c.dispose();
    }
    for (final f in _focus.values) {
      f.dispose();
    }
    super.dispose();
  }

  /// Empties the box that last posted (and closes it, if a reply). Call it once the words are saved.
  void clear() {
    setState(() {
      _draft(_posted).clear();
      if (_posted != _new && _replyingTo == _posted) _replyingTo = null;
    });
  }

  void _reply(String root) {
    setState(() => _replyingTo = root);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _node(root).requestFocus();
    });
  }

  void _send(String key) {
    final text = _draft(key).text.trim();
    if (text.isEmpty || widget.busy) return;
    _posted = key;
    widget.onPost?.call(UiCommentPost(text, key == _new ? null : key));
  }

  Widget _box(BuildContext context, String key, String label) {
    final t = context.ui;
    final strings = context.uiStrings;
    final controller = _draft(key);
    final me = widget.me;
    final wide = MediaQuery.sizeOf(context).width > 420;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () => _send(key),
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () => _send(key),
        if (key != _new) const SingleActivator(LogicalKeyboardKey.escape): () => setState(() => _replyingTo = null),
      },
      child: Row(key: ValueKey('ui-comment-box-$key'), crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: [
        if (me != null && wide)
          ExcludeSemantics(child: UiAvatar(size: UiSize.lg, image: me.avatar == null ? null : NetworkImage(me.avatar!), name: me.name)),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space2, children: [
            UiTextarea(
              controller: controller,
              focusNode: _node(key),
              placeholder: label,
              semanticLabel: label,
              rows: 1,
              autosize: true,
              maxRows: 6,
              maxLength: widget.maxLength,
              onChanged: (_) => setState(() {}),
            ),
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => Row(mainAxisAlignment: MainAxisAlignment.end, spacing: t.space2, children: [
                if (controller.text.length >= widget.maxLength * 0.8)
                  Expanded(
                    child: Semantics(liveRegion: true, child: Text('${controller.text.length} / ${widget.maxLength}', style: context.uiText.caption)),
                  ),
                if (key != _new) UiButton(label: strings.cancel, variant: UiButtonVariant.ghost, onPressed: () => setState(() => _replyingTo = null)),
                UiButton(
                  label: strings.commentPost,
                  loading: widget.busy && _posted == key,
                  onPressed: controller.text.trim().isEmpty ? null : () => _send(key),
                ),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final strings = context.uiStrings;
    final comments = widget.comments;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, spacing: t.space4, children: [
      if (widget.canWrite) _box(context, _new, widget.placeholder ?? strings.commentPlaceholder) else ?widget.signedOut,
      if (widget.loading && comments.isEmpty)
        Semantics(
          label: strings.loading,
          child: Column(spacing: t.space4, children: [
            for (var i = 0; i < 3; i++)
              Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: const [
                UiSkeleton(shape: UiSkeletonShape.circle, width: 32, height: 32),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8, children: [
                    UiSkeleton(shape: UiSkeletonShape.text, width: 100),
                    UiSkeleton(shape: UiSkeletonShape.text),
                  ]),
                ),
              ]),
          ]),
        )
      else if (comments.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(vertical: t.space6),
          child: Text(widget.emptyText ?? strings.commentNone, textAlign: TextAlign.center, style: context.uiText.body.copyWith(color: t.textMuted)),
        )
      else ...[
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: strings.comments,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space4, children: [
            for (final c in comments) _thread(context, c),
          ]),
        ),
        if (widget.hasMore)
          Center(child: UiButton(label: strings.commentLoadMore, variant: UiButtonVariant.outline, loading: widget.loading, onPressed: widget.onMore)),
      ],
    ]);
  }

  Widget _thread(BuildContext context, UiComment c) {
    final t = context.ui;
    final strings = context.uiStrings;
    final replying = widget.canWrite && _replyingTo == c.id;
    final narrow = MediaQuery.sizeOf(context).width <= 420;
    return Column(key: ValueKey(c.id), crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
      _comment(context, c, c.id),
      if (c.replies.isNotEmpty || c.moreReplies > 0 || replying)
        Container(
          margin: EdgeInsetsDirectional.only(start: narrow ? t.space1 : t.space4),
          padding: EdgeInsetsDirectional.only(start: narrow ? t.space2 : t.space3),
          decoration: BoxDecoration(border: BorderDirectional(start: BorderSide(color: t.border, width: 2))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            for (final r in c.replies) KeyedSubtree(key: ValueKey(r.id), child: _comment(context, r, c.id)),
            if (c.moreReplies > 0)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: _TextAction(label: uiFormatString(strings.commentMoreReplies, {'n': c.moreReplies}), onTap: () => widget.onMoreReplies?.call(c.id)),
              ),
            if (replying) _box(context, c.id, uiFormatString(strings.commentReplyTo, {'name': c.author})),
          ]),
        ),
    ]);
  }

  Widget _comment(BuildContext context, UiComment c, String root) {
    final t = context.ui;
    final text = context.uiText;
    final strings = context.uiStrings;
    final scope = UiLinkScope.maybeOf(context);
    final href = c.authorHref;
    final name = Text(c.author, style: text.label);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: [
      ExcludeSemantics(child: UiAvatar(image: c.avatar == null ? null : NetworkImage(c.avatar!), name: c.author)),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: [
          Wrap(spacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: [
            if (href == null)
              name
            else
              UiInteractive(
                onTap: scope == null ? null : () => scope.navigate(href),
                button: false,
                link: true,
                linkUrl: Uri.tryParse(href),
                pressScale: false,
                builder: (context, s) => DecoratedBox(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(t.radiusXs), boxShadow: s.focused ? t.focusRing : null),
                  child: name,
                ),
              ),
            if (c.badge != null) UiBadge(label: c.badge, tone: UiStatus.primary),
            Text(c.time, style: text.caption),
          ]),
          Text(c.text, style: text.body),
          Wrap(spacing: t.space1, crossAxisAlignment: WrapCrossAlignment.center, children: [
            _TextAction(
              semanticLabel: uiFormatString(strings.commentLike, {'name': c.author, 'n': c.likes}),
              label: c.likes > 0 ? '${c.likes}' : null,
              toggled: c.liked,
              color: c.liked ? t.accentStrong : null,
              leading: CustomPaint(size: const Size.square(16), painter: UiHeartPainter(color: c.liked ? t.accentStrong : t.textMuted, filled: c.liked)),
              onTap: () => widget.onLike?.call(c.id),
            ),
            if (widget.canWrite) _TextAction(label: strings.commentReply, onTap: () => _reply(root)),
          ]),
        ]),
      ),
      if (c.actions.isNotEmpty)
        UiMenu(
          items: [for (final a in c.actions) UiMenuItem(label: a.label, value: a.id, danger: a.danger)],
          onSelect: (item) => widget.onAction?.call(c.id, item.value),
          builder: (context, toggle, open) => UiIconButton(
            size: UiSize.sm,
            label: uiFormatString(strings.commentActions, {'name': c.author}),
            icon: const UiIcon(HugeIcons.strokeRoundedMoreHorizontal, size: 18),
            onPressed: toggle,
          ),
        ),
    ]);
  }
}

/// A quiet pill of words (and an icon) under a comment.
class _TextAction extends StatelessWidget {
  const _TextAction({required this.onTap, this.label, this.leading, this.color, this.toggled, this.semanticLabel});

  final VoidCallback onTap;
  final String? label;
  final Widget? leading;
  final Color? color;
  final bool? toggled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return UiInteractive(
      onTap: onTap,
      toggled: toggled,
      semanticLabel: semanticLabel,
      excludeChildSemantics: semanticLabel != null,
      builder: (context, s) => Container(
        constraints: BoxConstraints(minHeight: t.sizeSm, minWidth: t.sizeSm),
        padding: EdgeInsets.symmetric(horizontal: t.space2),
        decoration: BoxDecoration(
          color: s.hovered ? t.surfaceHover : null,
          borderRadius: BorderRadius.circular(context.uiTheme.radius(t.radiusPill)),
          boxShadow: s.focused ? t.focusRing : null,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, spacing: t.space1, children: [
          ?leading,
          if (label != null) Flexible(child: Text(label!, style: context.uiText.label.copyWith(color: color ?? (s.hovered ? t.text : t.textMuted)))),
        ]),
      ),
    );
  }
}

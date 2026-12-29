import 'package:flutter/widgets.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';
import 'media_page.dart' show DemoArt;

const _colors = [
  [Color(0xff3a1d8f), Color(0xffff4f8b)],
  [Color(0xff24124f), Color(0xff7a3cff)],
  [Color(0xffff4f8b), Color(0xffffb21c)],
  [Color(0xff155e75), Color(0xff7a3cff)],
];

/// `ui-cover-card` and `ui-cover-grid` (0.149.0).
class CoverCardsSection extends StatefulWidget {
  const CoverCardsSection({super.key});

  @override
  State<CoverCardsSection> createState() => _CoverCardsSectionState();
}

class _CoverCardsSectionState extends State<CoverCardsSection> {
  final Set<String> _saved = {};

  // The skeleton's shimmer never ends, so it is shown on request.
  bool _loading = false;

  Widget _save(String title) => UiIconButton(
        variant: UiButtonVariant.secondary,
        size: UiSize.sm,
        round: true,
        label: _saved.contains(title) ? 'Unsave $title' : 'Save $title',
        icon: CustomPaint(size: const Size.square(16), painter: UiHeartPainter(color: context.ui.text, filled: _saved.contains(title))),
        onPressed: () => setState(() => _saved.contains(title) ? _saved.remove(title) : _saved.add(title)),
      );

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Cover cards',
        widget: 'UiCoverCard · UiCoverGrid',
        summary: 'An upright cover with words under it (0.149.0): a story, a book, a print. The cover and title are one link and the creator a second; coverAction sits on the cover and never opens the card. The title stops at two lines. With no picture, or one that fails, the cover is a gradient of its colors. UiCoverGrid lays them out in columns of at least min, and always two on a phone.',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UiButton(label: _loading ? 'Hide loading' : 'Show loading', variant: UiButtonVariant.outline, size: UiSize.sm, onPressed: () => setState(() => _loading = !_loading)),
          ),
          UiCoverGrid(children: [
          UiCoverCard(
            title: 'The Tide Keeper',
            image: const DemoArt(Color(0xff3a1d8f), Color(0xffff4f8b), width: 400, height: 600),
            alt: 'A sunset over water',
            href: '/data',
            creator: 'Mira Sol',
            creatorHref: '/data',
            meta: const ['12 chapters', '3.4K reads'],
            badge: 'New',
            progress: 40,
            coverAction: _save('The Tide Keeper'),
          ),
          UiCoverCard(title: 'A very long title about a lighthouse, a ferry and everything that happened between them', creator: 'Ana Reyes', meta: const ['1 chapter'], colors: _colors[1], coverAction: _save('the long one')),
          UiCoverCard(title: 'Paper Moon', badge: 'Finished', progress: 100, colors: _colors[2], coverAction: _save('Paper Moon')),
          if (_loading) const UiCoverCard(title: 'Loading', loading: true),
          ]),
        ]),
        code: '''UiCoverGrid(children: [
  UiCoverCard(
    title: 'The Tide Keeper', src: coverUrl, href: '/s/tide-keeper',
    creator: 'Mira Sol', creatorHref: '/u/mira', meta: const ['12 chapters', '3.4K reads'],
    badge: 'New', progress: 40, coverAction: saveButton,
  ),
])''',
        api: const [
          ApiRow('title', 'String', 'Stops at two lines.'),
          ApiRow('src / image / alt', 'String? / ImageProvider? / String', 'The cover picture; image (an asset, a file) wins over src.'),
          ApiRow('href / target', 'String?', 'Makes the cover and title one link, followed through UiLinkScope. target is the web’s.'),
          ApiRow('ratio', 'double', 'Width over height of the cover.', def: '2 / 3'),
          ApiRow('creator / creatorHref / creatorAvatar', 'String?', 'The second line, with a link of its own.'),
          ApiRow('meta', 'List<String>', 'Short facts, joined by a dot.', def: '[]'),
          ApiRow('badge / badgeTone', 'String? / UiStatus?', 'A word on the cover; a null tone is the dark pill for pictures.'),
          ApiRow('progress', 'double?', '0 to 100: a thin bar at the foot of the cover.'),
          ApiRow('colors', 'List<Color>?', 'The gradient when there is no picture.'),
          ApiRow('loading', 'bool', 'A skeleton.', def: 'false'),
          ApiRow('coverAction', 'Widget?', 'A like or menu button on the cover.'),
          ApiRow('UiCoverGrid: min / gap', 'double / int', 'Narrowest column (never fewer than two columns) and the space step between.', def: '160 / 4'),
        ],
        callbacks: const [ApiRow('onActivate', 'VoidCallback?', 'A tap, when there is no href (or no UiLinkScope to follow it).')],
      );
}

/// `ui-shelf` (0.149.0).
class ShelfSection extends StatelessWidget {
  const ShelfSection({super.key});

  static const _titles = ['The Tide Keeper', 'Paper Moon', 'North of the Reef', 'Small Hours', 'The Glass Orchard', 'Ferry at Dawn', 'Lantern Street', 'Salt and Ink'];

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Shelf',
        widget: 'UiShelf',
        summary: 'A titled row that scrolls sideways (0.149.0), for covers or any cards. Each child is one item, itemWidth wide. Touch scrolls it; with a mouse, arrows appear only where there is somewhere to go.',
        demo: UiShelf(
          heading: 'Trending this week',
          description: 'What people are reading',
          href: '/layout',
          children: [
            for (final (i, title) in _titles.indexed)
              UiCoverCard(title: title, creator: const ['Mira Sol', 'Ana Reyes', 'Tom Baker'][i % 3], meta: ['${i + 3} chapters'], colors: _colors[i % 4], href: '/layout'),
          ],
        ),
        code: '''UiShelf(
  heading: 'Trending this week', description: 'What people are reading', href: '/trending',
  children: [for (final s in stories) UiCoverCard(title: s.title, href: s.url)],
)''',
        api: const [
          ApiRow('heading', 'String', 'The row’s heading, and its name to screen readers.'),
          ApiRow('description', 'String?', 'A line under it.'),
          ApiRow('href / linkLabel', 'String?', 'The link at the end of the heading; "See all" by default.'),
          ApiRow('itemWidth', 'double', 'The width of each item.', def: '168'),
          ApiRow('label', 'String?', 'Names the scrolling row, if the heading is not enough.'),
          ApiRow('children', 'List<Widget>', 'The items.'),
        ],
        callbacks: const [ApiRow('onSeeAll', 'VoidCallback?', 'The link, when there is no href.')],
      );
}

/// `ui-comment-thread` (0.149.0).
class CommentThreadSection extends StatefulWidget {
  const CommentThreadSection({super.key});

  @override
  State<CommentThreadSection> createState() => _CommentThreadSectionState();
}

class _CommentThreadSectionState extends State<CommentThreadSection> {
  final _thread = GlobalKey<UiCommentThreadState>();
  bool _signedIn = true;
  int _posted = 0;
  final Set<String> _liked = {'r1'};
  final List<(String?, String, String)> _new = [];

  List<UiComment> get _comments {
    UiComment mine((String?, String, String) c) => UiComment(id: c.$2, author: 'Sam Rivers', text: c.$3, time: 'now', mine: true, likes: _liked.contains(c.$2) ? 1 : 0, liked: _liked.contains(c.$2));
    List<UiComment> answers(String id) => [for (final c in _new) if (c.$1 == id) mine(c)];
    return [
      for (final c in _new.reversed)
        if (c.$1 == null) mine(c),
      UiComment(
        id: 'c1',
        author: 'Mira Sol',
        badge: 'Author',
        text: 'Thank you for reading.\nThe next chapter is out on Friday.',
        time: '2h',
        likes: _liked.contains('c1') ? 13 : 12,
        liked: _liked.contains('c1'),
        moreReplies: 3,
        replies: [UiComment(id: 'r1', author: 'Ana Reyes', text: 'Cannot wait!', time: '1h', likes: _liked.contains('r1') ? 2 : 1, liked: _liked.contains('r1')), ...answers('c1')],
      ),
      UiComment(
        id: 'c2',
        author: 'Tom Baker',
        text: 'The ferry scene was my favourite.',
        time: '5h',
        mine: true,
        likes: _liked.contains('c2') ? 1 : 0,
        liked: _liked.contains('c2'),
        actions: const [UiCommentAction(id: 'edit', label: 'Edit'), UiCommentAction(id: 'delete', label: 'Delete', danger: true)],
        replies: answers('c2'),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Comment thread',
        widget: 'UiCommentThread',
        summary: 'Comments with one level of replies and a box to write one (0.149.0). Text is plain text with line breaks kept; times arrive formatted. The app saves on onPost and then calls clear(), so nothing typed is lost when saving fails. With canWrite false the box and Reply give way to signedOut. Ctrl or Cmd + Enter posts.',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: [
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: UiButton(label: _signedIn ? 'Show signed out' : 'Show signed in', variant: UiButtonVariant.outline, size: UiSize.sm, onPressed: () => setState(() => _signedIn = !_signedIn)),
          ),
          UiCommentThread(
            key: _thread,
            comments: _comments,
            canWrite: _signedIn,
            me: const UiCommentUser(name: 'Sam Rivers'),
            hasMore: true,
            onMore: () {},
            onMoreReplies: (_) {},
            signedOut: const UiText('Sign in to join in.'),
            onPost: (p) {
              setState(() => _new.add((p.replyTo, 'new-${++_posted}', p.text)));
              _thread.currentState!.clear();
            },
            onLike: (id) => setState(() => _liked.contains(id) ? _liked.remove(id) : _liked.add(id)),
          ),
        ]),
        code: '''final thread = GlobalKey<UiCommentThreadState>();

UiCommentThread(
  key: thread, comments: comments, canWrite: signedIn, me: const UiCommentUser(name: 'Sam'), busy: saving,
  onPost: (post) async { await save(post.text, post.replyTo); thread.currentState!.clear(); },
  onLike: like, onAction: run, onMore: next, onMoreReplies: open,
)''',
        api: const [
          ApiRow('comments', 'List<UiComment>', 'Top-level comments, each with one level of replies.', def: '[]'),
          ApiRow('canWrite / signedOut', 'bool / Widget?', 'False swaps the box for signedOut and hides Reply.', def: 'true / null'),
          ApiRow('me', 'UiCommentUser?', 'The avatar beside the box.'),
          ApiRow('maxLength', 'int', 'A count shows from 80%.', def: '1000'),
          ApiRow('placeholder / emptyText', 'String?', 'Replace the default words.'),
          ApiRow('busy / loading / hasMore', 'bool', 'Posting; loading comments; more to load.', def: 'false'),
        ],
        callbacks: const [
          ApiRow('onPost', 'ValueChanged<UiCommentPost>?', 'text and replyTo (null: a new comment).'),
          ApiRow('onLike', 'ValueChanged<String>?', 'The comment id.'),
          ApiRow('onAction', 'void Function(String id, String action)?', 'A menu choice.'),
          ApiRow('onMore / onMoreReplies', 'VoidCallback? / ValueChanged<String>?', 'Load more comments, or a comment’s replies.'),
          ApiRow('UiCommentThreadState.clear()', 'void', 'Empties the box that last posted.'),
        ],
        shapes: '''UiComment(id, author, text, time, {authorHref, avatar, likes, liked, mine, badge,
  actions: [UiCommentAction(id, label, danger)], replies, moreReplies})''',
      );
}

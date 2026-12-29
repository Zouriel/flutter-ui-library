import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

const _comments = [
  UiComment(
    id: 'c1',
    author: 'Mira Sol',
    authorHref: '/u/mira',
    badge: 'Author',
    text: 'Thank you for reading.\nThe next chapter is out on Friday.',
    time: '2h',
    likes: 3,
    liked: true,
    actions: [UiCommentAction(id: 'delete', label: 'Delete', danger: true)],
    replies: [UiComment(id: 'r1', author: 'Ana', text: 'Cannot wait!', time: '1h')],
    moreReplies: 4,
  ),
  UiComment(id: 'c2', author: 'Tom', text: 'Second', time: '5h'),
];

class _Log {
  final posts = <UiCommentPost>[];
  final likes = <String>[];
  final actions = <String>[];
  final replies = <String>[];
  var mores = 0;
}

Widget _thread(_Log log, {GlobalKey<UiCommentThreadState>? key, bool canWrite = true, bool busy = false, bool loading = false, bool hasMore = false, List<UiComment> comments = _comments, int maxLength = 20}) =>
    SingleChildScrollView(
      child: UiCommentThread(
        key: key,
        comments: comments,
        canWrite: canWrite,
        busy: busy,
        loading: loading,
        hasMore: hasMore,
        maxLength: maxLength,
        me: const UiCommentUser(name: 'Sam Rivers'),
        signedOut: const Text('Sign in to join in'),
        onPost: log.posts.add,
        onLike: log.likes.add,
        onAction: (id, action) => log.actions.add('$id:$action'),
        onMore: () => log.mores++,
        onMoreReplies: log.replies.add,
      ),
    );

Finder _box(String key) => find.byKey(ValueKey('ui-comment-box-$key'));
Finder _field(String key) => find.descendant(of: _box(key), matching: find.byType(EditableText));
String _text(WidgetTester tester, String key) => tester.widget<EditableText>(_field(key)).controller.text;
Finder _post(String key) => find.descendant(of: _box(key), matching: find.text('Post'));

void main() {
  testWidgets('posts the trimmed words and keeps them until clear()', (tester) async {
    final log = _Log();
    final key = GlobalKey<UiCommentThreadState>();
    await pumpUi(tester, _thread(log, key: key));
    await tester.tap(_post(''));
    expect(log.posts, isEmpty);
    await tester.enterText(_field(''), '  hello  ');
    await tester.pump();
    await tester.tap(_post(''));
    expect(log.posts, [const UiCommentPost('hello')]);
    expect(_text(tester, ''), '  hello  ');
    key.currentState!.clear();
    await tester.pump();
    expect(_text(tester, ''), '');
  });

  testWidgets('opens one reply box under the thread, posts to the top comment, and closes it on clear()', (tester) async {
    final log = _Log();
    final key = GlobalKey<UiCommentThreadState>();
    await pumpUi(tester, _thread(log, key: key), size: const Size(390, 1600));
    await tester.enterText(_field(''), 'my own draft');
    await tester.pump();
    // The second Reply belongs to the reply under c1.
    await tester.tap(find.text('Reply').at(1));
    await tester.pumpAndSettle();
    expect(_box('c1'), findsOneWidget);
    expect(tester.widget<EditableText>(_field('c1')).focusNode.hasFocus, isTrue);
    await tester.enterText(_field('c1'), 'same here');
    await tester.pump();
    await tester.tap(_post('c1'));
    expect(log.posts, [const UiCommentPost('same here', 'c1')]);
    key.currentState!.clear();
    await tester.pumpAndSettle();
    expect(_box('c1'), findsNothing);
    expect(_text(tester, ''), 'my own draft');
  });

  testWidgets('posts with Ctrl+Enter, and not while busy', (tester) async {
    final log = _Log();
    Future<void> ctrlEnter() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }

    await pumpUi(tester, _thread(log));
    await tester.enterText(_field(''), 'hi');
    await ctrlEnter();
    expect(log.posts.length, 1);
    await tester.pumpWidget(UiApp(home: _thread(log, busy: true)));
    await tester.pump(const Duration(milliseconds: 300));
    await ctrlEnter();
    expect(log.posts.length, 1);
  });

  testWidgets('reports likes, menu choices, more replies and more comments', (tester) async {
    final log = _Log();
    await pumpUi(tester, _thread(log, hasMore: true), size: const Size(390, 1600));
    // Text is shown as it came, line breaks and all.
    expect(find.text('Thank you for reading.\nThe next chapter is out on Friday.'), findsOneWidget);
    final handle = tester.ensureSemantics();
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Like the comment by Tom (0)'));
    expect(log.likes, ['c2']);
    await tester.tap(find.byType(UiIconButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(log.actions, ['c1:delete']);
    await tester.tap(find.text('Show 4 more replies'));
    expect(log.replies, ['c1']);
    await tester.tap(find.text('Load more comments'));
    expect(log.mores, 1);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('shows the signed-out widget instead of the box, and no Reply', (tester) async {
    await pumpUi(tester, _thread(_Log(), canWrite: false), size: const Size(390, 1600));
    expect(find.text('Sign in to join in'), findsOneWidget);
    expect(find.byType(UiTextarea), findsNothing);
    expect(find.text('Reply'), findsNothing);
  });

  testWidgets('counts only near the limit, stops at it, and shows the empty words', (tester) async {
    await pumpUi(tester, _thread(_Log()));
    await tester.enterText(_field(''), 'short');
    await tester.pump();
    expect(find.textContaining('/ 20'), findsNothing);
    await tester.enterText(_field(''), 'seventeen letters and then some');
    await tester.pump();
    expect(find.text('20 / 20'), findsOneWidget);
    await pumpUi(tester, _thread(_Log(), comments: const []));
    expect(find.text('No comments yet'), findsOneWidget);
    await tester.pumpWidget(UiApp(home: _thread(_Log(), comments: const [], loading: true)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(UiSkeleton), findsWidgets);
    expect(find.text('No comments yet'), findsNothing);
  });

  testWidgets('fits a narrow phone with long words', (tester) async {
    await pumpUi(
      tester,
      SizedBox(width: 288, child: _thread(_Log(), comments: const [UiComment(id: 'x', author: 'Averyveryverylongnamewithoutanyspacesatallinit', text: 'Supercalifragilisticexpialidociousandthensomemorewithoutspaces', time: '2h', replies: [UiComment(id: 'y', author: 'B', text: 'ok', time: '1h')])])),
      size: const Size(320, 1600),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('golden', (tester) async {
    await expectThemedGolden(tester, 'comment_thread_artsies', themes: const [UiThemeName.artsies, UiThemeName.artsiesDark], height: 520, (context) => _thread(_Log(), hasMore: true));
  });
}

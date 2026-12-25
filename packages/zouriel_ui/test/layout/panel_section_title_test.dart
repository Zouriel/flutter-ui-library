import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// How far below its baseline the text of [of] is drawn, in logical pixels.
Future<double> _depth(WidgetTester tester, Finder of) async {
  const scale = 4.0;
  final text = tester.renderObject<RenderParagraph>(find.descendant(of: of, matching: find.byType(RichText)).first);
  final boundary = tester.renderObject<RenderRepaintBoundary>(of);
  final at = text.localToGlobal(Offset.zero, ancestor: boundary);
  final baseline = at.dy + text.getDryBaseline(text.constraints, TextBaseline.alphabetic)!;
  final (bytes, w, h) = (await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: scale);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    return (data!, image.width, image.height);
  }))!;
  // Only the columns the text covers, down to where nothing is drawn any more.
  final from = (at.dx * scale).ceil(), to = ((at.dx + text.size.width) * scale).floor().clamp(0, w);
  final top = (baseline * scale).round();
  var deepest = top;
  for (var y = top; y < h && y < top + 12 * scale; y++) {
    final first = bytes.getUint32((y * w + from) * 4);
    for (var x = from; x < to; x++) {
      if (bytes.getUint32((y * w + x) * 4) != first) deepest = y + 1;
    }
  }
  return (deepest - top) / scale;
}

void main() {
  for (final long in [false, true]) {
    testWidgets('a title keeps the bottoms of its letters${long ? ', cut short with an ellipsis too' : ''}', (tester) async {
      final title = long ? 'Typography gypq gypq gypq gypq' : 'Typgq';
      await pumpUi(
        tester,
        Column(mainAxisSize: MainAxisSize.min, children: [
          RepaintBoundary(
            key: const Key('section'),
            child: SizedBox(width: 160, child: UiPanelSection(title: title, titleCase: UiTitleCase.sentence, open: false, child: const SizedBox())),
          ),
          // The same letters with room to spare.
          RepaintBoundary(
            key: const Key('free'),
            child: Builder(builder: (context) => Text(title, maxLines: 1, softWrap: false, overflow: TextOverflow.visible, style: context.uiText.label.copyWith(fontSize: 13, height: 3, letterSpacing: 0))),
          ),
        ]),
      );
      final free = await _depth(tester, find.byKey(const Key('free')));
      expect(free, greaterThan(2));
      expect(await _depth(tester, find.byKey(const Key('section'))), closeTo(free, 0.3));
    });
  }
}

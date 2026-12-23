import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// 0.131.0: UiScrollStory, words that scroll past a visual that stays put.

const _wide = Size(1200, 800), _phone = Size(390, 800);

void main() {
  final seen = <double>[], steps = <int>[], taps = <String>[];
  setUp(() {
    seen.clear();
    steps.clear();
    taps.clear();
  });

  Widget story({int step = 0, bool atStart = false, double after = 600}) => SingleChildScrollView(
        child: Column(children: [
          UiScrollStory(
            step: step,
            visualAtStart: atStart,
            onProgress: seen.add,
            onStepChanged: steps.add,
            lead: const SizedBox(height: 300, child: Text('Lead')),
            visual: GestureDetector(
              key: const ValueKey('visual'),
              behavior: HitTestBehavior.opaque,
              onTap: () => taps.add('visual'),
              child: const Text('Visual'),
            ),
            steps: const [Text('One'), Text('Two')],
          ),
          SizedBox(height: after),
        ]),
      );
  ScrollPosition position(WidgetTester t) => t.state<ScrollableState>(find.byType(Scrollable).first).position;
  Future<void> to(WidgetTester t, double y) async {
    position(t).jumpTo(y);
    await t.pump();
  }

  test('position: 0 up to the lead, whole on each panel, a fraction between, and stops at the last', () {
    const a = [100.0, 500.0, 900.0];
    expect([0.0, 100.0, 300.0, 500.0, 800.0, 5000.0].map((y) => uiStoryPosition(a, y)), [0, 0, .5, 1, 1.75, 2]);
    expect(uiStoryPosition([0], 400), 0);
  });

  testWidgets('wide: the visual stays put beside the words, which take a window each', (t) async {
    await pumpUi(t, story(), size: _wide);
    final visual = find.byKey(const ValueKey('visual'));
    final y = t.getTopLeft(visual).dy;
    expect(t.getTopLeft(visual).dx, greaterThan(t.getTopRight(find.text('Lead')).dx));
    await to(t, 800);
    expect(t.getTopLeft(visual).dy, y);
    expect(t.getCenter(find.text('One')).dy, closeTo(400, 1));
    expect(seen.last, closeTo(1, .01));
    await to(t, 1200);
    expect(seen.last, closeTo(1.5, .01));
    await to(t, 1600);
    expect(steps, [1, 2]);
    // Past the last step it leaves with the story.
    await to(t, 1800);
    expect(t.getTopLeft(visual).dy, closeTo(y - 200, 1));
  });

  testWidgets('narrow: the lead, then the visual pins to the top with the steps in the space under it', (t) async {
    await pumpUi(t, story(), size: _phone);
    final visual = find.byKey(const ValueKey('visual'));
    expect(t.getTopLeft(visual).dy, greaterThan(300));
    expect(seen.last, 0);
    await to(t, 500);
    final y = t.getTopLeft(visual).dy;
    expect(y, lessThan(20));
    await to(t, 700);
    expect(t.getTopLeft(visual).dy, y);
    t.state<ScrollableState>(find.byType(Scrollable).first);
    // The step is read in the band under the visual.
    final one = position(t).pixels + t.getCenter(find.text('One')).dy - (800 * .56 + 800) / 2;
    await to(t, one);
    expect(seen.last, closeTo(1, .01));
  });

  testWidgets('the pinned visual still takes taps where it is drawn', (t) async {
    await pumpUi(t, story(), size: _wide);
    await to(t, 900);
    await t.tapAt(t.getCenter(find.byKey(const ValueKey('visual'))));
    expect(taps, ['visual']);
  });

  testWidgets('a new step scrolls there', (t) async {
    await pumpUi(t, story(), size: _wide);
    await pumpUi(t, story(step: 2), size: _wide);
    await t.pumpAndSettle();
    expect(position(t).pixels, closeTo(1600, 1));
    expect(seen.last, closeTo(2, .01));
  });

  testWidgets('visualAtStart swaps the sides, and right to left mirrors them', (t) async {
    await pumpUi(t, story(atStart: true), size: _wide);
    expect(t.getTopLeft(find.byKey(const ValueKey('visual'))).dx, lessThan(t.getTopLeft(find.text('Lead')).dx));
    await pumpUi(t, Directionality(textDirection: TextDirection.rtl, child: story()), size: _wide);
    expect(t.getTopLeft(find.byKey(const ValueKey('visual'))).dx, lessThan(t.getTopLeft(find.text('Lead')).dx));
  });
}

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

/// The open timeline (0.132.0): the film, the selected row in view, quiet rows and folding.
class _Host extends StatefulWidget {
  const _Host({this.labels = true, this.film = const [], this.selected = 'r9'});
  final bool labels;
  final List<ImageProvider?> film;
  final String? selected;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late String? selected = widget.selected;
  double playhead = 0;
  double zoom = 1;
  final toggled = <String>[];
  final scrubs = <double>[];
  List<UiSequencerRow> rows = [
    const UiSequencerRow(id: 'g', label: 'Hero', start: 0, end: 100, quiet: true, expandable: true),
    for (var i = 0; i < 12; i++) UiSequencerRow(id: 'r$i', label: 'Row $i', start: 0, end: 50),
  ];
  void update(VoidCallback f) => setState(f);

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 390,
        height: 200,
        child: UiSequencer(
          rows: rows,
          rowHeight: 40,
          showLabels: widget.labels,
          thumbnails: widget.film,
          zoom: zoom,
          end: 60,
          selectedRowId: selected,
          onSelectedRowIdChanged: (v) => setState(() => selected = v),
          playhead: playhead,
          onPlayheadChanged: (v) => setState(() => playhead = v),
          onScrub: scrubs.add,
          onRowToggle: toggled.add,
        ),
      );
}

_HostState _host(WidgetTester t) => t.state<_HostState>(find.byType(_Host));
double _scroll(WidgetTester t) => t.widgetList<Scrollable>(find.byType(Scrollable)).where((s) => s.axisDirection == AxisDirection.down).first.controller!.offset;
final _pixel = MemoryImage(base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=='));

void main() {
  testWidgets('the selected row comes to the nearest edge: at once on opening, gently after, and not for one picked in it', (tester) async {
    await tester.pumpWidget(const UiApp(home: Align(alignment: Alignment.topLeft, child: _Host())));
    await tester.pump();
    // Row 10 ends at 440, and 160 of the rows can be seen.
    expect(_scroll(tester), 280);
    final h = _host(tester);
    h.update(() => h.selected = 'g');
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_scroll(tester), inExclusiveRange(0, 280));
    await tester.pumpAndSettle();
    expect(_scroll(tester), 0);
    // Already in view: nothing moves. Half under the edge and picked there: nothing either.
    h.update(() => h.selected = 'r2');
    await tester.pumpAndSettle();
    expect(_scroll(tester), 0);
    await tester.drag(find.text('Row 1'), const Offset(0, -20), warnIfMissed: false);
    await tester.pumpAndSettle();
    final at = _scroll(tester);
    await tester.tap(find.text('Row 2'));
    await tester.pumpAndSettle();
    expect(_scroll(tester), at);
    // Moving it in the list isn't choosing it.
    h.update(() => h.rows = h.rows.reversed.toList());
    await tester.pumpAndSettle();
    expect(_scroll(tester), at);
  });

  testWidgets('waits for a row that is folded away', (tester) async {
    await pumpUi(tester, const _Host());
    final h = _host(tester);
    h.update(() => h.selected = 'child');
    await tester.pumpAndSettle();
    expect(_scroll(tester), 280);
    h.update(() => h.rows = [const UiSequencerRow(id: 'child', label: 'Child', start: 0, end: 10), ...h.rows]);
    await tester.pumpAndSettle();
    expect(_scroll(tester), 0);
  });

  testWidgets('one film under the ruler, over the bars, that stays as rows scroll, zooms with them and scrubs', (tester) async {
    await pumpUi(tester, _Host(labels: false, film: [_pixel, null, _pixel, _pixel], selected: null));
    expect(find.byType(Image), findsNWidgets(3));
    var film = tester.getRect(find.byType(Image).first).expandToInclude(tester.getRect(find.byType(Image).last));
    // The timeline's own width, 24 in from both ends on a touch screen; under a 40px ruler.
    expect(film, const Rect.fromLTRB(24, 39, 366, 75));
    expect(tester.getRect(find.byType(Image).at(1)).left, closeTo(24 + 342 / 2, 0.5));
    await tester.tapAt(const Offset(24 + 342 / 4, 60));
    await tester.pumpAndSettle();
    expect(_host(tester).playhead, closeTo(25, 0.5));
    expect(_host(tester).scrubs, hasLength(1));
    await tester.drag(find.byType(UiSequencer), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(_scroll(tester), greaterThan(0));
    expect(tester.getRect(find.byType(Image).first).top, 39);
    _host(tester).update(() => _host(tester).zoom = 2);
    await tester.pumpAndSettle();
    film = tester.getRect(find.byType(Image).first).expandToInclude(tester.getRect(find.byType(Image).last));
    expect(film.width, closeTo(390 * 2 - 48, 0.5));
  });

  testWidgets('folds a group from its label without selecting it, by keyboard too', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, const _Host(selected: null));
    final fold = find.bySemanticsLabel('Expand Hero');
    expect(tester.getSemantics(fold), isSemantics(isButton: true, hasExpandedState: true, isExpanded: false));
    await tester.tap(fold);
    expect(_host(tester).toggled, ['g']);
    expect(_host(tester).selected, isNull);
    // The names line up, arrow or not.
    expect(tester.getTopLeft(find.text('Hero')).dx, tester.getTopLeft(find.text('Row 0')).dx);
    // Ruler's playhead, then the arrow.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(_host(tester).toggled, ['g', 'g']);
    _host(tester).update(() => _host(tester).rows = [_host(tester).rows.first.copyWith(expanded: true)]);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Collapse Hero'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('without labels the arrow is on the bar, a finger wide, or beside a bar too short for it', (tester) async {
    await pumpUi(tester, const _Host(labels: false, selected: null));
    Finder fold() => find.byWidgetPredicate((w) => w is UiInteractive && w.semanticLabel == 'Expand Hero');
    expect(tester.getRect(fold()), const Rect.fromLTWH(24, 40, 48, 39));
    await tester.tap(fold());
    expect(_host(tester).toggled, ['g']);
    expect(_host(tester).selected, isNull);
    // Past it, the bar is still the bar.
    await tester.tapAt(const Offset(200, 60));
    await tester.pump();
    expect(_host(tester).selected, 'g');
    await tester.pumpAndSettle(const Duration(seconds: 3));
    _host(tester).update(() => _host(tester).rows = [const UiSequencerRow(id: 'g', label: 'Hero', start: 90, end: 100, expandable: true)]);
    await tester.pumpAndSettle();
    final bar = 24 + 342 * 0.9;
    expect(tester.getRect(fold()).right, closeTo(bar - 24, 0.5));
  });

  testWidgets('golden: film, a quiet row, a hovered bar and the selected one', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(300, 176));
    await expectThemedGolden(tester, 'sequencer_open_timeline', width: 560, height: 330, (context) => Column(children: [
          for (final labels in [true, false])
            Expanded(
              child: UiSequencer(
                showLabels: labels,
                labelWidth: 210,
                rowHeight: labels ? 34 : 30,
                thumbnails: [for (var i = 0; i < 6; i++) i == 2 ? null : _pixel],
                end: 80,
                playhead: 30,
                selectedRowId: labels ? 'b' : 'g',
                selectedKeyframeId: 'k2',
                markers: const [UiSequencerMarker(at: 0, label: 'Intro'), UiSequencerMarker(at: 45, label: 'Gallery')],
                rows: const [
                  UiSequencerRow(id: 'g', label: 'Hero', kind: 'Group', start: 0, end: 80, expandable: true, expanded: true),
                  UiSequencerRow(id: 'q', label: 'Paper', kind: 'Image', start: 0, end: 80, quiet: true, depth: 1),
                  UiSequencerRow(id: 'a', label: 'Title', kind: 'Text', start: 10, end: 60, depth: 1),
                  UiSequencerRow(id: 'b', label: 'Names', kind: 'Text', start: 20, end: 70, keyframes: [UiSequencerKeyframe(id: 'k1', at: 0.2), UiSequencerKeyframe(id: 'k2', at: 0.6)]),
                ],
              ),
            ),
        ]));
    await mouse.removePointer();
    debugDefaultTargetPlatformOverride = null;
  });
}

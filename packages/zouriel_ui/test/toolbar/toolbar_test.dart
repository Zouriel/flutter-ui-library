import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

const _names = ['Bold', 'Italic', 'Underline', 'Align', 'Colour', 'Copy', 'Delete'];
Finder _button(String name) => find.byWidgetPredicate((w) => w is UiIconButton && w.label == name);
final _bar = find.byType(UiFloatingToolbar);

class _Host extends StatefulWidget {
  const _Host({super.key, this.anchor, this.avoid, this.orientation, this.slider = false});
  final Rect? anchor, avoid;
  final Axis? orientation;
  final bool slider;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late Rect? anchor = widget.anchor;
  late List<String> names = _names;
  bool quiet = false;
  final pressed = <String>[];
  final key = GlobalKey<UiFloatingToolbarState>();
  final before = FocusNode(), after = FocusNode();
  void update(VoidCallback f) => setState(f);

  @override
  Widget build(BuildContext context) => Column(children: [
        UiButton(focusNode: before, onPressed: () {}, child: const Text('Before')),
        Expanded(
          child: Stack(children: [
            UiFloatingToolbar(
              key: key,
              label: 'Selection',
              anchor: anchor,
              avoid: widget.avoid,
              orientation: widget.orientation,
              quiet: quiet,
              items: [
                for (final n in names)
                  UiToolbarItem(
                    label: n,
                    group: n == 'Copy',
                    keepOpen: n == 'Colour',
                    child: UiTooltip(message: n, child: UiIconButton(icon: const UiIcon(HugeIcons.strokeRoundedCopy01), label: n, size: UiSize.sm, onPressed: () => pressed.add(n))),
                  ),
                if (widget.slider) UiToolbarItem(label: 'Size', child: SizedBox(width: 100, child: UiSlider(value: 40, onChanged: (_) {}, label: 'Size'))),
              ],
            ),
          ]),
        ),
        UiButton(focusNode: after, onPressed: () {}, child: const Text('After')),
      ]);
}

_HostState _host(WidgetTester t) => t.state<_HostState>(find.byType(_Host));

/// The bar itself: the box its named semantics is on.
Rect _rect(WidgetTester t) => t.getRect(find.descendant(of: _bar, matching: find.byType(DecoratedBox)).first);
double _opacity(WidgetTester t) => t.widget<AnimatedOpacity>(find.descendant(of: _bar, matching: find.byType(AnimatedOpacity)).first).opacity;

void main() {
  const desktop = Size(1200, 800);

  testWidgets('hidden without an anchor; above the object with one, and follows moveTo', (tester) async {
    await pumpUi(tester, const _Host(), size: desktop);
    expect(_opacity(tester), 0);
    expect(find.bySemanticsLabel('Bold'), findsNothing);
    final h = _host(tester);
    h.update(() => h.anchor = const Rect.fromLTWH(500, 300, 100, 60));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    final origin = tester.getTopLeft(find.byType(Stack).last).dy;
    final stack = tester.getRect(find.byWidgetPredicate((w) => w is Stack && w.children.length == 1 && w.children.first is UiFloatingToolbar));
    final at = _rect(tester);
    expect(at.center.dx, closeTo(550, 1));
    expect(at.bottom, closeTo(stack.top + 300 - 12, 1));
    expect(origin, isNotNull);
    h.key.currentState!.moveTo(const Rect.fromLTWH(700, 400, 100, 60));
    await tester.pump();
    expect(_rect(tester).center.dx, closeTo(750, 1));
    expect(_rect(tester).size, at.size);
  });

  testWidgets('a column beside the frame when there is room, a row by the object when not or when told', (tester) async {
    Future<Rect> at(Rect avoid, [Axis? o]) async {
      await pumpUi(tester, _Host(key: UniqueKey(), anchor: const Rect.fromLTWH(500, 300, 60, 60), avoid: avoid, orientation: o), size: desktop);
      return _rect(tester);
    }

    const roomy = Rect.fromLTWH(300, 20, 400, 600);
    var r = await at(roomy);
    expect(r.height, greaterThan(r.width * 4));
    expect(r.left, 712);
    expect(_host(tester).key.currentState!.vertical, isTrue);
    r = await at(const Rect.fromLTWH(20, 20, 1160, 600));
    expect(r.width, greaterThan(r.height * 4));
    r = await at(roomy, Axis.horizontal);
    expect(r.width, greaterThan(r.height * 4));
    r = await at(const Rect.fromLTWH(20, 20, 1160, 600), Axis.vertical);
    expect(r.height, greaterThan(r.width * 4));
  });

  testWidgets('tooltips open beside a column, away from the frame, and above a row', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    Future<Rect> tip(Rect anchor, Rect? avoid) async {
      await pumpUi(tester, _Host(key: UniqueKey(), anchor: anchor, avoid: avoid), size: desktop);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(_button('Italic')));
      await tester.pumpAndSettle();
      final r = tester.getRect(find.byType(UiTooltipPanel));
      await mouse.removePointer();
      return r;
    }

    const avoid = Rect.fromLTWH(300, 20, 400, 600);
    var r = await tip(const Rect.fromLTWH(600, 300, 60, 60), avoid);
    expect(r.left, greaterThan(_rect(tester).right));
    r = await tip(const Rect.fromLTWH(310, 300, 60, 60), avoid);
    expect(r.right, lessThan(_rect(tester).left));
    r = await tip(const Rect.fromLTWH(600, 300, 60, 60), null);
    expect(r.bottom, lessThanOrEqualTo(tester.getRect(_button('Italic')).top));
    debugDefaultTargetPlatformOverride = null;
  });

  group('More', () {
    testWidgets('on a phone, what does not fit is under it with its label; a press on the name works and closes it', (tester) async {
      await pumpUi(tester, const _Host(anchor: Rect.fromLTWH(100, 300, 100, 60)), size: const Size(320, 700));
      expect(_button('Bold'), findsOneWidget);
      expect(_button('Delete'), findsNothing);
      final bar = _rect(tester);
      expect(bar.left, greaterThanOrEqualTo(8));
      expect(bar.right, lessThanOrEqualTo(312));
      await tester.tap(_button('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(_host(tester).pressed, ['Delete']);
      expect(find.text('Delete'), findsNothing);

      // A press on the control itself is one press; one that keeps the menu open does. Narrower, so that one is in it.
      await pumpUi(tester, const _Host(key: ValueKey('narrow'), anchor: Rect.fromLTWH(100, 300, 100, 60)), size: const Size(260, 700));
      await tester.tap(_button('More'));
      await tester.pumpAndSettle();
      await tester.tap(_button('Colour'));
      await tester.pumpAndSettle();
      expect(_host(tester).pressed, ['Colour']);
      expect(find.text('Copy'), findsOneWidget);
      await tester.tap(_button('Copy'));
      await tester.pumpAndSettle();
      expect(_host(tester).pressed, ['Colour', 'Copy']);
      expect(find.text('Copy'), findsNothing);
    });

    testWidgets('comes back out when there is room again, and closes while quiet', (tester) async {
      await pumpUi(tester, const _Host(anchor: Rect.fromLTWH(100, 300, 100, 60)), size: const Size(320, 700));
      await tester.tap(_button('More'));
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      final h = _host(tester);
      h.update(() => h.quiet = true);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsNothing);
      h.update(() {
        h.quiet = false;
        h.names = ['Bold', 'Delete'];
      });
      await tester.pumpAndSettle();
      expect(_button('Delete'), findsOneWidget);
      expect(_button('More'), findsNothing);
    });

    testWidgets('opens from the keyboard on its first control, and Escape gives focus back', (tester) async {
      await pumpUi(tester, const _Host(anchor: Rect.fromLTWH(100, 300, 100, 60)), size: const Size(320, 700));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.end);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Delete'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(_host(tester).pressed, hasLength(1));
      expect(find.text('Delete'), findsNothing);
    });
  });

  testWidgets('out of the way at once while quiet, and back 120ms after', (tester) async {
    await pumpUi(tester, const _Host(anchor: Rect.fromLTWH(500, 300, 100, 60)), size: desktop);
    final h = _host(tester);
    final at = tester.getCenter(_button('Bold'));
    h.update(() => h.quiet = true);
    await tester.pump();
    expect(_opacity(tester), 0);
    await tester.tapAt(at);
    expect(h.pressed, isEmpty);
    h.update(() => h.quiet = false);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 0);
    await tester.pump(const Duration(milliseconds: 30));
    expect(_opacity(tester), 1);
    await tester.tapAt(at);
    expect(h.pressed, ['Bold']);
  });

  testWidgets('one Tab stop for its buttons, moved by the arrows; a slider keeps its own', (tester) async {
    await pumpUi(tester, const _Host(anchor: Rect.fromLTWH(500, 300, 100, 60), slider: true), size: desktop);
    bool on(String name) => Focus.of(tester.element(find.descendant(of: _button(name), matching: find.byType(Center)).first)).hasPrimaryFocus;
    final h = _host(tester);
    h.before.requestFocus();
    await tester.pump();
    Future<void> key(LogicalKeyboardKey k) async {
      await tester.sendKeyEvent(k);
      await tester.pump();
    }

    await key(LogicalKeyboardKey.tab);
    expect(on('Bold'), isTrue);
    await key(LogicalKeyboardKey.arrowRight);
    await key(LogicalKeyboardKey.arrowRight);
    expect(on('Underline'), isTrue);
    await key(LogicalKeyboardKey.home);
    await key(LogicalKeyboardKey.arrowLeft);
    expect(on('Delete'), isTrue);
    // Past the other buttons to the slider, which keeps its arrows, then out.
    await key(LogicalKeyboardKey.tab);
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<UiSlider>(), isNotNull);
    await key(LogicalKeyboardKey.arrowRight);
    expect(FocusManager.instance.primaryFocus!.context!.findAncestorWidgetOfExactType<UiSlider>(), isNotNull);
    await key(LogicalKeyboardKey.tab);
    expect(h.after.hasPrimaryFocus, isTrue);
    // Back to the button that last had it.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await key(LogicalKeyboardKey.tab);
    await key(LogicalKeyboardKey.tab);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    expect(on('Delete'), isTrue);
  });

  group('UiToolRail', () {
    List<UiTool> tools() => const [
          UiTool(id: 'select', label: 'Select', icon: HugeIcons.strokeRoundedCursor01, shortcut: 'V'),
          UiTool(id: 'text', label: 'Text', icon: HugeIcons.strokeRoundedText),
          UiTool(id: 'shapes', label: 'Shapes', icon: HugeIcons.strokeRoundedShapes, disabled: true),
          UiTool(id: 'draw', label: 'Draw', icon: HugeIcons.strokeRoundedPencilEdit01, group: true),
          UiTool(id: 'media', label: 'Media', icon: HugeIcons.strokeRoundedImage01, toggle: false),
        ];
    const extra = [UiTool(id: 'time', label: 'Countdown', icon: HugeIcons.strokeRoundedTimer01, shortcut: 'C')];

    Widget rail({double? height, double? width, String? value, List<UiTool> more = const [], ValueChanged<UiTool>? onSelect}) => SizedBox(
          height: height,
          width: width,
          child: UiToolRail(
            label: 'Tools',
            tools: tools(),
            more: more,
            value: value,
            orientation: width == null ? Axis.vertical : Axis.horizontal,
            onSelect: onSelect,
          ),
        );

    testWidgets('shows each tool with its name, the one in use selected, and one that only acts without a state', (tester) async {
      final handle = tester.ensureSemantics();
      final picked = <String>[];
      await pumpUi(tester, rail(height: 600, value: 'text', onSelect: (t) => picked.add(t.id)));
      expect(tester.getSize(find.byType(UiToolRail)).width, 74);
      expect(tester.getSemantics(find.bySemanticsLabel('Text')), isSemantics(isButton: true, isSelected: true, hasSelectedState: true));
      expect(tester.getSemantics(find.bySemanticsLabel('Media')), isSemantics(isButton: true, hasSelectedState: false));
      await tester.tap(find.text('Media'));
      await tester.tap(find.text('Shapes'), warnIfMissed: false);
      expect(picked, ['media']);
      expect(find.text('More'), findsNothing);
      handle.dispose();
    });

    for (final horizontal in [false, true]) {
      testWidgets('tools that do not fit go under More${horizontal ? ' in a row' : ''}, which shows the one in use is there', (tester) async {
        final handle = tester.ensureSemantics();
        final picked = <String>[];
        await pumpUi(tester, rail(height: horizontal ? null : 240, width: horizontal ? 280 : null, value: 'draw', more: extra, onSelect: (t) => picked.add(t.id)));
        expect(find.text('Text'), findsOneWidget);
        expect(find.text('Draw'), findsNothing);
        final size = tester.getSize(find.byType(UiToolRail));
        expect(horizontal ? size.width : size.height, lessThanOrEqualTo(horizontal ? 280 : 240));
        final t = tester.element(find.text('More')).ui;
        expect(tester.widget<Text>(find.text('More')).style!.color, t.primary);
        await tester.tap(find.text('More'));
        await tester.pumpAndSettle();
        expect(find.text('Countdown'), findsOneWidget);
        expect(find.text('C'), findsOneWidget);
        await tester.tap(find.text('Draw'));
        await tester.pumpAndSettle();
        expect(picked, ['draw']);
        expect(find.text('Countdown'), findsNothing);
        handle.dispose();
      });
    }

    testWidgets('one Tab stop, then the arrows, past a tool that is off', (tester) async {
      final picked = <String>[];
      await pumpUi(tester, rail(height: 600, onSelect: (t) => picked.add(t.id)));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(picked, ['draw']);
    });
  });

  testWidgets('golden: a row above, a column beside, and the rail', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    await expectThemedGolden(tester, 'toolbar_rail', width: 460, height: 440, settle: true, (context) {
      final t = context.ui;
      final items = [
        for (final (n, i) in const [('Bold', HugeIcons.strokeRoundedTextBold), ('Italic', HugeIcons.strokeRoundedTextItalic), ('Copy', HugeIcons.strokeRoundedCopy01), ('Delete', HugeIcons.strokeRoundedDelete02)])
          UiToolbarItem(label: n, group: n == 'Copy', child: UiIconButton(icon: UiIcon(i), label: n, size: UiSize.sm, onPressed: () {})),
      ];
      return Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
        const UiToolRail(label: 'Tools', value: 'text', tools: [
          UiTool(id: 'select', label: 'Select', icon: HugeIcons.strokeRoundedCursor01),
          UiTool(id: 'text', label: 'Text', icon: HugeIcons.strokeRoundedText),
          UiTool(id: 'shapes', label: 'Shapes', icon: HugeIcons.strokeRoundedShapes),
          UiTool(id: 'draw', label: 'Draw', icon: HugeIcons.strokeRoundedPencilEdit01, group: true),
          UiTool(id: 'time', label: 'Countdown', icon: HugeIcons.strokeRoundedTimer01),
          UiTool(id: 'media', label: 'Media', icon: HugeIcons.strokeRoundedImage01),
          UiTool(id: 'music', label: 'Music', icon: HugeIcons.strokeRoundedMusicNote01),
        ]),
        Expanded(
          child: Stack(children: [
            Positioned.fill(child: ColoredBox(color: t.surfaceSubtle)),
            Positioned(left: 20, top: 90, width: 200, height: 60, child: ColoredBox(color: t.surface)),
            Positioned(left: 20, top: 200, width: 200, height: 160, child: ColoredBox(color: t.surface)),
            UiFloatingToolbar(label: 'Row', items: items, anchor: const Rect.fromLTWH(20, 90, 200, 60)),
            UiFloatingToolbar(label: 'Column', items: items, anchor: const Rect.fromLTWH(150, 240, 40, 40), avoid: const Rect.fromLTWH(20, 200, 200, 160)),
          ]),
        ),
      ]);
    });
    debugDefaultTargetPlatformOverride = null;
  });
}

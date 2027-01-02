import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';
import 'media_helpers.dart';

const _menu = [
  UiMenuItem(label: 'Change cover', value: 'change'),
  UiMenuItem(label: 'Remove cover', value: 'remove', danger: true),
];

void main() {
  testWidgets('image enables on-media ink; no image uses the page surface and ordinary ink', (tester) async {
    final image = await testImage(tester);
    await pumpUi(tester, UiCoverHero(image: image, child: const UiText('Eid party', variant: UiTextVariant.h2)));
    var context = tester.element(find.byType(UiCoverHero));
    expect(find.byType(Image), findsOneWidget);
    expect(tester.widget<Text>(find.text('Eid party')).style!.color, context.ui.mediaOnScrim);

    await pumpUi(tester, const UiCoverHero(child: UiText('Eid party', variant: UiTextVariant.h2)));
    context = tester.element(find.byType(UiCoverHero));
    expect(find.byType(Image), findsNothing);
    expect(tester.widget<Text>(find.text('Eid party')).style!.color, context.ui.text);
  });

  testWidgets('a failed image falls back cleanly', (tester) async {
    await pumpUi(tester, UiCoverHero(image: MemoryImage(Uint8List.fromList([1, 2, 3])), child: const UiText('Event')));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(tester.widget<Text>(find.text('Event')).style!.color, tester.element(find.byType(UiCoverHero)).ui.text);
  });

  testWidgets('tap, right-click and long-press open the editable cover menu and selection is reported', (tester) async {
    final picked = <String>[];
    final image = await testImage(tester);
    await pumpUi(tester, UiCoverHero(image: image, coverMenu: _menu, onCoverMenuSelected: (item) => picked.add(item.value)));
    await tester.tap(find.bySemanticsLabel('Change cover image'));
    await tester.pumpAndSettle();
    expect(find.text('Remove cover'), findsOneWidget);
    await tester.tap(find.text('Remove cover'));
    await tester.pumpAndSettle();
    expect(picked, ['remove']);

    await tester.tap(find.bySemanticsLabel('Change cover image'), buttons: kSecondaryMouseButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Change cover'), findsOneWidget);
    await tester.tapAt(const Offset(380, 800));
    await tester.pumpAndSettle();
    await tester.longPress(find.bySemanticsLabel('Change cover image'));
    await tester.pumpAndSettle();
    expect(find.text('Change cover'), findsOneWidget);
  });

  testWidgets('top slots mirror in RTL and the body width changes at 600', (tester) async {
    Widget hero(TextDirection direction, double width) => Directionality(
      textDirection: direction,
      child: SizedBox(width: width, child: const UiCoverHero(
        topStart: SizedBox(key: Key('start'), width: 30, height: 20),
        topEnd: SizedBox(key: Key('end'), width: 30, height: 20),
        child: SizedBox(key: Key('body'), height: 20),
      )),
    );
    await pumpUi(tester, hero(TextDirection.ltr, 390));
    var space4 = tester.element(find.byType(UiCoverHero)).ui.space4;
    expect(tester.getTopLeft(find.byKey(const Key('start'))).dx, lessThan(tester.getTopLeft(find.byKey(const Key('end'))).dx));
    expect(tester.getSize(find.byKey(const Key('body'))).width, closeTo((390 - space4 * 2) * 0.85, 0.01));
    await pumpUi(tester, hero(TextDirection.rtl, 700), size: const Size(700, 844));
    space4 = tester.element(find.byType(UiCoverHero)).ui.space4;
    expect(tester.getTopLeft(find.byKey(const Key('start'))).dx, greaterThan(tester.getTopLeft(find.byKey(const Key('end'))).dx));
    expect(tester.getSize(find.byKey(const Key('body'))).width, closeTo((700 - space4 * 2) * 0.69, 0.01));
  });

  testWidgets('while repositioning the hero chrome fades out and takes no touches; a drag from the title moves the photo', (tester) async {
    final image = await testImage(tester);
    tester.view.gestureSettings = ui.GestureSettings(physicalTouchSlop: 8 * tester.view.devicePixelRatio);
    addTearDown(tester.view.reset);
    Future<void> pump(bool repo) => pumpUi(tester, UiCoverHero(
      image: image, minHeight: 300, repositionable: repo,
      topStart: const UiText('Back'),
      child: const UiText('Eid party', variant: UiTextVariant.h2),
    ));
    double opacity() => tester.widget<AnimatedOpacity>(find.ancestor(of: find.text('Eid party'), matching: find.byType(AnimatedOpacity)).first).opacity;
    bool ignoring() => tester.widget<IgnorePointer>(find.ancestor(of: find.text('Eid party'), matching: find.byType(IgnorePointer)).first).ignoring;
    await pump(false);
    expect(opacity(), 1);
    expect(ignoring(), isFalse);
    await pump(true);
    await tester.pumpAndSettle();
    expect(opacity(), 0);
    expect(ignoring(), isTrue);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    final state = tester.state<UiRepositionState>(find.byType(UiReposition));
    expect(state.layoutReady, isTrue);
    final before = state.draftPosition;
    await tester.dragFrom(tester.getCenter(find.text('Eid party')), const Offset(-40, -20), kind: PointerDeviceKind.touch);
    await tester.pump();
    expect(state.draftPosition, isNot(before));
    await pump(false);
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    expect(ignoring(), isFalse);
  });

  testWidgets('on a white picture the controls and the copy stand out at 4.5:1, below a status bar too', (tester) async {
    final white = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      final png = await (await recorder.endRecording().toImage(40, 30)).toByteData(format: ui.ImageByteFormat.png);
      return MemoryImage(png!.buffer.asUint8List());
    }))!;
    const boundary = Key('b'), back = Key('back'), options = Key('options'), title = Key('title'), when = Key('when');
    for (final (theme, bar, buttons) in [(UiThemeName.dark, 0.0, true), (UiThemeName.light, 59.0, true), (UiThemeName.light, 0.0, false)]) {
      await pumpUi(tester, theme: theme, RepaintBoundary(
        key: boundary,
        child: UiCoverHero(
          image: white,
          topStart: Padding(padding: EdgeInsets.only(top: bar), child: const SizedBox(key: back, width: 110, height: 32)),
          topEnd: Padding(padding: EdgeInsets.only(top: bar), child: const SizedBox(key: options, width: 90, height: 32)),
          actions: buttons ? const SizedBox(width: 90, height: 32) : null,
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(key: title, width: 320, height: 70), SizedBox(key: when, width: 200, height: 18)]),
        ),
      ));
      await tester.runAsync(() => precacheImage(white, tester.element(find.byKey(title))));
      await tester.pumpAndSettle();
      final origin = tester.getTopLeft(find.byKey(boundary));
      final shot = (await tester.runAsync(() async {
        final image = await tester.renderObject<RenderRepaintBoundary>(find.byKey(boundary)).toImage();
        return (image.width, (await image.toByteData())!);
      }))!;
      double against(Offset at) {
        final i = ((at.dy - origin.dy).floor() * shot.$1 + (at.dx - origin.dx).floor()) * 4, b = shot.$2;
        final under = Color.fromARGB(255, b.getUint8(i), b.getUint8(i + 1), b.getUint8(i + 2));
        return 1.05 / (under.computeLuminance() + 0.05);
      }

      for (final k in [back, options, title, when]) {
        final r = tester.getRect(find.byKey(k)).deflate(1);
        for (final at in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
          expect(against(at), greaterThanOrEqualTo(4.5), reason: '$k at $at, $theme, status bar $bar, buttons $buttons');
        }
      }
      // The picture itself still shows between them.
      expect(against(Offset(tester.getCenter(find.byKey(title)).dx, tester.getTopLeft(find.byKey(title)).dy - 75)), lessThan(6));
    }
  });

  testWidgets('golden: cover hero in dark and light themes', (tester) async {
    final image = await testImage(tester, w: 600, h: 340, seed: 1);
    await expectThemedGoldenAfter(
      tester,
      'cover_hero',
      height: 304,
      (context) => UiCoverHero(
        image: image,
        coverMenu: _menu,
        topStart: UiButton(label: 'Your events', variant: UiButtonVariant.ghost, size: UiSize.sm, onPressed: () {}),
        topEnd: UiIconButton(icon: const UiIcon(HugeIcons.strokeRoundedMoreVertical), label: 'Options', size: UiSize.sm, onPressed: () {}),
        actions: UiButton(label: 'Share with client', onPressed: () {}),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: 4, children: [
          UiText('Eid party', variant: UiTextVariant.h2),
          UiText('Saturday 12 December · Malé', variant: UiTextVariant.caption),
        ]),
      ),
      before: (tester) async {
        await tester.runAsync(() async {
          await precacheImage(image, tester.element(find.byType(UiCoverHero).first));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });
}

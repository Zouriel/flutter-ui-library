import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../helpers.dart';

const _long = 'The wedding of Aishath Nazaahath and Mohamed Ibrahim at the Sunset Ballroom, Kurumba Maldives Resort, and the party after it';

Widget _wide({
  String title = 'Our wedding',
  ImageProvider? image = const _PendingImage(),
  VoidCallback? onTap,
  String? semanticLabel,
  bool pending = false,
  UiRepositionPosition position = const UiRepositionPosition(),
  TextDirection? dir,
}) {
  final card = UiPhotoCard(
    size: UiPhotoCardSize.wide,
    image: image,
    title: title,
    description: 'by Studio Reef · 312 photos',
    badge: 'Not shown to guests',
    semanticLabel: semanticLabel,
    pending: pending,
    position: position,
    onTap: onTap,
  );
  return dir == null ? card : Directionality(textDirection: dir, child: card);
}

void main() {
  testWidgets('is one button named by its own words, by tap and by keyboard', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    await pumpUi(tester, _wide(onTap: () => taps++));
    final node = tester.getSemantics(find.byType(UiInteractive)).getSemanticsData();
    expect(node.flagsCollection.isButton, isTrue);
    for (final words in ['Our wedding', 'by Studio Reef · 312 photos', 'Not shown to guests']) {
      expect(node.label, contains(words));
    }
    await tester.tap(find.text('Our wedding'));
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(taps, 2);
    handle.dispose();
  });

  testWidgets('semanticLabel replaces the words; without onTap nothing is pressable', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpUi(tester, _wide(semanticLabel: 'Open our wedding album', onTap: () {}));
    expect(tester.getSemantics(find.byType(UiInteractive)).label, 'Open our wedding album');
    await pumpUi(tester, _wide());
    expect(find.byType(UiInteractive), findsNothing);
    handle.dispose();
  });

  testWidgets('3:2 on a phone, 21:9 from 640 of its own width, never over 400', (tester) async {
    for (final (screen, width, height) in [(390.0, 360.0, 240.0), (1440.0, 600.0, 400.0), (1440.0, 700.0, 300.0), (1440.0, 1400.0, 400.0)]) {
      await pumpUi(tester, SizedBox(width: width, child: _wide()), size: Size(screen, 900));
      final r = tester.getSize(find.byType(UiPhotoCard));
      expect(r.width, width);
      expect(r.height, moreOrLessEquals(height, epsilon: 0.5));
    }
  });

  testWidgets('keeps the focal point the crop was given', (tester) async {
    await pumpUi(tester, _wide(position: const UiRepositionPosition(x: 20, y: 75)));
    final a = tester.widget<Image>(find.byType(Image)).alignment as Alignment;
    expect(a.x, moreOrLessEquals(-0.6));
    expect(a.y, moreOrLessEquals(0.5));
  });

  testWidgets('a long title stops after two lines; big text makes the card taller, never clipped', (tester) async {
    for (final width in [280.0, 360.0, 1000.0]) {
      await pumpUi(tester, SizedBox(width: width, child: _wide(title: _long * 2)), size: const Size(1100, 900));
      expect(tester.takeException(), isNull);
      final title = tester.renderObject<RenderParagraph>(find.byKey(const ValueKey('ui-photo-card-title')));
      expect(title.didExceedMaxLines, isTrue);
    }
    await pumpUi(
      tester,
      MediaQuery(
        data: const MediaQueryData(size: Size(390, 1400), textScaler: TextScaler.linear(3)),
        child: SizedBox(width: 280, child: _wide(title: _long)),
      ),
      size: const Size(390, 1400),
    );
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(UiPhotoCard));
    expect(card.height, greaterThan(280 * 2 / 3));
    expect(tester.getRect(find.byKey(const ValueKey('ui-photo-card-title'))).top, greaterThanOrEqualTo(card.top));
  });

  testWidgets('right to left, the words start on the right', (tester) async {
    await pumpUi(tester, SizedBox(width: 360, child: _wide(dir: TextDirection.rtl)));
    final card = tester.getRect(find.byType(UiPhotoCard));
    expect(card.right - tester.getRect(find.text('by Studio Reef · 312 photos')).right, lessThan(24));
  });

  testWidgets('a picture that fails, or none, leaves a low band in the primary colour; a new picture is tried', (tester) async {
    await pumpUi(tester, SizedBox(width: 360, child: _wide(image: const _FailingImage())));
    expect(find.byType(Image), findsNothing);
    expect(tester.getSize(find.byType(UiPhotoCard)).height, inInclusiveRange(128, 180));
    expect(find.byType(UiScrim), findsNothing);
    await pumpUi(tester, SizedBox(width: 360, child: _wide()));
    expect(find.byType(Image), findsOneWidget);
    await pumpUi(tester, SizedBox(width: 360, child: _wide(image: null)));
    expect(tester.getSize(find.byType(UiPhotoCard)).height, inInclusiveRange(128, 180));
  });

  testWidgets('pending is a named shimmer in the same shape with nothing to press', (tester) async {
    final handle = tester.ensureSemantics();
    var taps = 0;
    tester.view.physicalSize = const Size(390, 844) * tester.view.devicePixelRatio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(UiApp(home: Align(alignment: Alignment.topLeft, child: SizedBox(width: 360, child: _wide(pending: true, onTap: () => taps++)))));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    expect(find.text('Our wedding'), findsNothing);
    expect(tester.getSize(find.byType(UiPhotoCard)).height, moreOrLessEquals(240, epsilon: 0.5));
    await tester.tap(find.byType(UiPhotoCard));
    expect(taps, 0);
    await tester.pumpWidget(const SizedBox());
    handle.dispose();
  });

  testWidgets('hovering underlines the title and zooms the photo a little; not under reduced motion', (tester) async {
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
    Future<double> hover(bool still) async {
      await pumpUi(tester, MediaQuery(data: MediaQueryData(size: const Size(390, 844), disableAnimations: still), child: _wide(onTap: () {})));
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(tester.getCenter(find.byType(UiPhotoCard)));
      await tester.pumpAndSettle();
      final p = tester.renderObject<RenderParagraph>(find.byKey(const ValueKey('ui-photo-card-title')));
      expect(p.text.style!.decoration, TextDecoration.underline);
      final scale = tester.widget<AnimatedScale>(find.ancestor(of: find.byType(Image), matching: find.byType(AnimatedScale)).first).scale;
      await mouse.removePointer();
      return scale;
    }

    expect(await hover(false), 1.03);
    expect(await hover(true), 1);
  });

  testWidgets('behind every line of words a white photo is dark enough for the text (4.5:1) in every theme', (tester) async {
    late ui.Image white;
    await tester.runAsync(() async {
      final r = ui.PictureRecorder();
      Canvas(r).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      white = await r.endRecording().toImage(8, 8);
    });
    for (final theme in UiThemeName.values) {
      late UiTokens t;
      await pumpUi(
        tester,
        RepaintBoundary(
          child: SizedBox(width: 360, child: Builder(builder: (context) {
            t = context.ui;
            return _wide(image: _ReadyImage(white));
          })),
        ),
        theme: theme,
      );
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.ancestor(of: find.byType(UiPhotoCard), matching: find.byType(RepaintBoundary)).first);
      late ByteData bytes;
      late int w;
      await tester.runAsync(() async {
        final shot = await boundary.toImage();
        w = shot.width;
        bytes = (await shot.toByteData())!;
      });
      final origin = boundary.localToGlobal(Offset.zero);
      final title = tester.getRect(find.byKey(const ValueKey('ui-photo-card-title')));
      // The column just before the words, at the top of the title: the lightest place text can sit on.
      final x = (title.left - origin.dx - 3).round(), y = (title.top - origin.dy + 1).round();
      final i = (y * w + x) * 4;
      final behind = Color.fromARGB(255, bytes.getUint8(i), bytes.getUint8(i + 1), bytes.getUint8(i + 2));
      final a = t.mediaOnScrim.computeLuminance(), b = behind.computeLuminance();
      final ratio = ((a > b ? a : b) + 0.05) / ((a > b ? b : a) + 0.05);
      expect(ratio, greaterThanOrEqualTo(4.5), reason: '$theme: $behind behind the title');
    }
  });

  testWidgets('golden: wide with and without a picture', (tester) async {
    late ui.Image white;
    await tester.runAsync(() async {
      final r = ui.PictureRecorder();
      Canvas(r).drawColor(const Color(0xFFFFFFFF), BlendMode.src);
      white = await r.endRecording().toImage(8, 8);
    });
    await expectThemedGolden(
      tester,
      'photo_card_wide',
      height: 460,
      themes: const [UiThemeName.dark, UiThemeName.light],
      (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: [
        _wide(image: _ReadyImage(white), onTap: () {}),
        _wide(image: null, onTap: () {}),
      ]),
    );
  });

  testWidgets('the other sizes and the stacked layout lay out, narrow and wide', (tester) async {
    for (final width in [320.0, 1200.0]) {
      for (final layout in UiPhotoCardLayout.values) {
        for (final size in UiPhotoCardSize.values) {
          await pumpUi(
            tester,
            SizedBox(width: width == 320 ? 288 : 560, child: UiPhotoCard(title: _long, description: 'Open now', kicker: 'New', badge: 'Draft', linkLabel: 'See it', size: size, layout: layout, image: const _PendingImage(), onTap: () {})),
            size: Size(width, 1200),
          );
          expect(tester.takeException(), isNull, reason: '$width $layout $size');
        }
      }
    }
  });
}

class _PendingImage extends ImageProvider<_PendingImage> {
  const _PendingImage();
  @override
  Future<_PendingImage> obtainKey(ImageConfiguration configuration) => Future.value(this);
  @override
  ImageStreamCompleter loadImage(_PendingImage key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(Completer<ImageInfo>().future);
}

class _FailingImage extends ImageProvider<_FailingImage> {
  const _FailingImage();
  @override
  Future<_FailingImage> obtainKey(ImageConfiguration configuration) => Future.value(this);
  @override
  ImageStreamCompleter loadImage(_FailingImage key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(Future.error(Exception('404')));
}

class _ReadyImage extends ImageProvider<_ReadyImage> {
  const _ReadyImage(this.image);
  final ui.Image image;
  @override
  Future<_ReadyImage> obtainKey(ImageConfiguration configuration) => Future.value(this);
  @override
  ImageStreamCompleter loadImage(_ReadyImage key, ImageDecoderCallback decode) => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image.clone())));
}

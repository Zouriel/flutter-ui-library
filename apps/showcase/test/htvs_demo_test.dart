import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zouriel_ui/htvs.dart';
import 'package:zouriel_ui/zouriel_ui.dart';
import 'package:zouriel_ui_showcase/pages/htvs_demo.dart';

class _Page extends UiHtvsSurface {
  _Page(this.events);
  final UiHtvsSurfaceEvents events;
  String? html;
  @override
  Widget view() => const SizedBox.expand();
  @override
  Future<void> loadUri(Uri uri) async {}
  @override
  Future<void> loadHtml(String html) async => this.html = html;
  @override
  Future<void> tell(Object? data) async {}
}

void main() {
  testWidgets('the HTVS demo shows its story and how far it was read', (tester) async {
    _Page? page;
    await tester.runAsync(() async {
      await tester.pumpWidget(UiApp(home: SingleChildScrollView(child: HtvsDemo(surface: (e, _) => page = _Page(e)))));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pump();
    expect(page!.html, contains('The boat that waited'));
    page!.events.onLoaded();
    page!.events.onMessage({'progress': 42});
    page!.events.onMessage('something else');
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Scroll the story: 42% read'), findsOneWidget);
  });
}

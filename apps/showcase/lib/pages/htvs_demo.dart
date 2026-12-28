import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:zouriel_ui/htvs.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

/// A small story in the viewer, and how far the reader is, which the page itself says.
class HtvsDemo extends StatefulWidget {
  const HtvsDemo({super.key, this.surface});

  /// Tests pass their own web view.
  final UiHtvsSurfaceFactory? surface;

  @override
  State<HtvsDemo> createState() => _HtvsDemoState();
}

class _HtvsDemoState extends State<HtvsDemo> {
  late final Future<String> _story = rootBundle.loadString('assets/demo/htvs-story.html');
  num _progress = 0;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final phone = widget.surface != null || (!kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS));
    if (!phone) return const UiText('The phone web view this uses runs on Android and iOS.', variant: UiTextVariant.caption);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: t.space2,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 390),
          height: 560,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radiusLg)),
          child: FutureBuilder(
            future: _story,
            builder: (context, story) => story.hasData
                ? UiHtvsViewer(
                    title: 'The boat that waited',
                    html: story.data,
                    fullscreen: true,
                    surface: widget.surface ?? uiHtvsWebViewSurface,
                    onMessage: (said) {
                      if (said case {'progress': final num p}) setState(() => _progress = p);
                    },
                  )
                : const SizedBox(),
          ),
        ),
        UiText('Scroll the story: ${_progress.round()}% read', variant: UiTextVariant.caption),
      ],
    );
  }
}

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

import '../button/button.dart';
import '../core/icon.dart';
import '../feedback/spinner.dart';
import '../theme/app.dart';
import '../theme/theme.dart';
import 'surface.dart';

/// Where a viewer's page is: still arriving, on screen, or not there after [UiHtvsViewer.timeout].
enum UiHtvsState { loading, ready, failed }

/// Speaks to the page in a [UiHtvsViewer], from outside it.
class UiHtvsController {
  _UiHtvsViewerState? _viewer;

  UiHtvsState get state => _viewer?._state ?? UiHtvsState.loading;

  /// Hands the page a message (`window.addEventListener('message', …)` in the page hears it).
  /// [data] is anything JSON can hold.
  Future<void> tell(Object? data) async => _viewer?._surface.tell(data);

  /// Loads the page again from the start.
  void reload() => _viewer?._load();
}

/// `ui-htvs-viewer`: shows an HTVS (hypertext visual story): a finished, scroll-driven page such as an
/// invitation or an illustrated story, from its address ([src]) or its [html].
///
/// The page is given nothing of the app's: no token, no files, no way to call into it beyond
/// [onMessage]. It can't go anywhere else either: a link the reader taps is stopped and handed to
/// [onLink], and without one nothing happens.
///
/// It fills the space its parent gives ([maxHeight] where that has no end), and the page scrolls inside
/// it. With [interactive] false it is a picture of the page: no scrolling, tapping or screen reader.
///
/// Unlike the web's frame, a web view keeps cookies between pages of the same site.
class UiHtvsViewer extends StatefulWidget {
  const UiHtvsViewer({
    super.key,
    this.src,
    this.html,
    required this.title,
    this.controller,
    this.interactive = true,
    this.fullscreen = false,
    this.timeout = const Duration(seconds: 20),
    this.maxHeight,
    this.loading,
    this.onLoaded,
    this.onFailed,
    this.onLink,
    this.onMessage,
    this.surface = uiHtvsWebViewSurface,
  });

  /// The page's address, http or https. Anything else shows the failed state.
  final String? src;

  /// The page's whole HTML, instead of an address.
  final String? html;

  /// What the page is, for screen readers ("Aisha and Yoosuf's invitation").
  final String title;
  final UiHtvsController? controller;

  /// False makes it a picture of the page.
  final bool interactive;

  /// Show the full screen button.
  final bool fullscreen;

  /// How long a page may take before it counts as failed; zero waits for ever.
  final Duration timeout;

  /// The viewer's height when its parent leaves it unbounded (default 70% of the screen).
  final double? maxHeight;

  /// Shown while the page arrives, instead of the spinner.
  final Widget? loading;
  final VoidCallback? onLoaded;

  /// The page didn't arrive, or its address isn't one a page can be opened from.
  final VoidCallback? onFailed;

  /// The reader tapped a link in the page. Open it if the app wants to.
  final ValueChanged<Uri>? onLink;

  /// Something the page said with `parent.postMessage`. From the page: don't trust it.
  final ValueChanged<Object?>? onMessage;

  /// The web view to draw with; a test passes its own.
  final UiHtvsSurfaceFactory surface;

  /// The address if a page may be opened from it, else null.
  static Uri? address(String? src) {
    final uri = Uri.tryParse((src ?? '').trim());
    return uri != null && (uri.isScheme('https') || uri.isScheme('http')) && uri.host.isNotEmpty ? uri : null;
  }

  @override
  State<UiHtvsViewer> createState() => _UiHtvsViewerState();
}

class _UiHtvsViewerState extends State<UiHtvsViewer> {
  late UiHtvsSurface _surface;
  bool _made = false, _full = false;
  final ValueNotifier<UiHtvsState> _where = ValueNotifier(UiHtvsState.loading);
  Timer? _timer;
  UiPageRoute<void>? _route;

  UiHtvsState get _state => _where.value;
  bool get _usable => widget.html != null || UiHtvsViewer.address(widget.src) != null;

  @override
  void initState() {
    super.initState();
    widget.controller?._viewer = this;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_made) return;
    _made = true;
    _surface = widget.surface(
      UiHtvsSurfaceEvents(
        onLoaded: _loaded,
        onFailed: _fail,
        onLink: (to) => widget.onLink?.call(to),
        onMessage: (data) => widget.onMessage?.call(data),
      ),
      context.ui.bg,
    );
    _load();
  }

  @override
  void didUpdateWidget(UiHtvsViewer old) {
    super.didUpdateWidget(old);
    if (old.controller != widget.controller) {
      if (old.controller?._viewer == this) old.controller?._viewer = null;
      widget.controller?._viewer = this;
    }
    if (old.src != widget.src || old.html != widget.html) _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    // The full screen shows this viewer's page: it goes when the viewer does.
    if (_route case final route?) {
      WidgetsBinding.instance.addPostFrameCallback((_) => route.isActive ? route.navigator?.removeRoute(route) : null);
    }
    if (widget.controller?._viewer == this) widget.controller?._viewer = null;
    _surface.dispose();
    _where.dispose();
    super.dispose();
  }

  void _load() {
    _timer?.cancel();
    _where.value = UiHtvsState.loading;
    final html = widget.html, uri = UiHtvsViewer.address(widget.src);
    if (html == null && uri == null) {
      // Said after the build this may be part of.
      if (widget.src != null) scheduleMicrotask(_fail);
      return;
    }
    if (widget.timeout > Duration.zero) _timer = Timer(widget.timeout, _fail);
    unawaited((html != null ? _surface.loadHtml(html) : _surface.loadUri(uri!)).catchError((Object _) => _fail()));
  }

  void _loaded() {
    // A page that comes after the timeout is still welcome.
    if (!mounted || _state == UiHtvsState.ready) return;
    _timer?.cancel();
    _where.value = UiHtvsState.ready;
    widget.onLoaded?.call();
  }

  void _fail() {
    // Once it is on screen, a late complaint about one of its parts doesn't take it away.
    if (!mounted || _state != UiHtvsState.loading) return;
    _timer?.cancel();
    _where.value = UiHtvsState.failed;
    widget.onFailed?.call();
  }

  Future<void> _openFull() async {
    // One web view can't be in two places: it leaves this one before the other is built, and comes back only
    // once the full screen has finished closing (a route is popped before it is gone).
    setState(() => _full = true);
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final route = _route = UiPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Shortcuts(
        shortcuts: const {SingleActivator(LogicalKeyboardKey.escape): DismissIntent()},
        child: Actions(
          actions: {DismissIntent: CallbackAction<DismissIntent>(onInvoke: (_) => Navigator.of(context).maybePop())},
          child: Focus(autofocus: true, child: _page(context, full: true)),
        ),
      ),
    );
    unawaited(Navigator.of(context, rootNavigator: true).push<void>(route));
    await route.completed;
    _route = null;
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) setState(() => _full = false);
  }

  Widget _page(BuildContext context, {required bool full}) {
    final t = context.ui, words = context.uiStrings;
    return ColoredBox(
      color: t.bg,
      child: ValueListenableBuilder(
        valueListenable: _where,
        builder: (context, state, _) => Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              excluding: !widget.interactive || state != UiHtvsState.ready,
              child: IgnorePointer(
                ignoring: !widget.interactive || state != UiHtvsState.ready,
                child: AnimatedOpacity(
                  opacity: state == UiHtvsState.ready ? 1 : 0,
                  duration: context.uiAnimate ? t.motionBase : Duration.zero,
                  curve: t.easeStandard,
                  child: Semantics(container: true, label: widget.title, child: _usable ? _surface.view() : const SizedBox()),
                ),
              ),
            ),
            if (state == UiHtvsState.loading) Center(child: widget.loading ?? const UiSpinner(size: 28)),
            if (state == UiHtvsState.failed)
              Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(t.space4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(words.htvsFailed, textAlign: TextAlign.center, style: context.uiText.caption.copyWith(color: t.textMuted)),
                      ),
                      if (_usable) ...[
                        SizedBox(height: t.space3),
                        UiButton(
                          variant: UiButtonVariant.outline,
                          icon: const UiIcon(HugeIcons.strokeRoundedRefresh),
                          label: words.tryAgain,
                          onPressed: _load,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (widget.fullscreen)
              PositionedDirectional(
                end: 0,
                bottom: 0,
                child: SafeArea(
                  // Inside another screen its own safe area is already outside.
                  left: full, top: full, right: full, bottom: full,
                  child: Padding(
                    padding: EdgeInsets.all(t.space3),
                    child: DecoratedBox(
                      decoration: BoxDecoration(color: t.surfaceRaised, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(context.uiTheme.radius()), boxShadow: t.shadow2),
                      child: UiIconButton(
                        icon: UiIcon(full ? HugeIcons.strokeRoundedArrowShrink02 : HugeIcons.strokeRoundedFullScreen),
                        label: full ? words.exitFullscreen : words.fullscreen,
                        onPressed: full ? () => Navigator.of(context).maybePop() : _openFull,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SizedBox(
      width: box.maxWidth.isFinite ? box.maxWidth : MediaQuery.sizeOf(context).width,
      height: box.maxHeight.isFinite ? box.maxHeight : widget.maxHeight ?? MediaQuery.sizeOf(context).height * 0.7,
      child: _full ? ColoredBox(color: context.ui.bg) : ClipRect(child: _page(context, full: false)),
    ),
  );
}

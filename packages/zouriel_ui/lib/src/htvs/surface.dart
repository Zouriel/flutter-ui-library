import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// What a page tells the viewer as it loads and is used.
class UiHtvsSurfaceEvents {
  const UiHtvsSurfaceEvents({required this.onLoaded, required this.onFailed, required this.onLink, required this.onMessage});
  final VoidCallback onLoaded;
  final VoidCallback onFailed;

  /// The page wants to go somewhere else. It isn't let: the viewer decides what happens with the address.
  final ValueChanged<Uri> onLink;
  final ValueChanged<Object?> onMessage;
}

/// The web view a page is drawn in. A test supplies its own, so it needs no platform view.
abstract class UiHtvsSurface {
  Widget view();
  Future<void> loadUri(Uri uri);
  Future<void> loadHtml(String html);

  /// Runs the page's `message` listeners with [data].
  Future<void> tell(Object? data);
  void dispose() {}
}

typedef UiHtvsSurfaceFactory = UiHtvsSurface Function(UiHtvsSurfaceEvents events, Color background);

/// The phone's own web view (`webview_flutter`: Android and iOS).
UiHtvsSurface uiHtvsWebViewSurface(UiHtvsSurfaceEvents events, Color background) => _WebViewSurface(events, background);

class _WebViewSurface extends UiHtvsSurface {
  _WebViewSurface(this._events, Color background) {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(background)
      // The one thing the page can reach: a string in, nothing back.
      ..addJavaScriptChannel('UiHtvs', onMessageReceived: (m) {
        Object? data;
        try {
          data = jsonDecode(m.message);
        } on FormatException {
          return;
        }
        if (!_gone) _events.onMessage(data);
      })
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (r) {
            if (!r.isMainFrame) return NavigationDecision.navigate;
            final to = Uri.tryParse(r.url);
            if (_own(to)) return NavigationDecision.navigate;
            // Before the page is there nobody can have tapped anything: its address is sending us on to another.
            if (!_there && _uri != null && to != null && (to.isScheme('https') || to.isScheme('http'))) {
              _uri = to;
              return NavigationDecision.navigate;
            }
            if (to != null && !_gone) _events.onLink(to);
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (_gone) return;
            // A page a server refuses "finishes" too, as an error page.
            if (_refused) return _events.onFailed();
            _there = true;
            // As on the web, where the page speaks to the page around it with parent.postMessage. At the top
            // of its own window parent is the window itself, so its own messages are passed on from there.
            _controller.runJavaScript(
              '(()=>{if(window.__uiHtvs)return;window.__uiHtvs=1;addEventListener("message",e=>{'
              'if(e.source!==window)return;try{UiHtvs.postMessage(JSON.stringify(e.data===undefined?null:e.data))}catch(_){}});})()',
            );
            _events.onLoaded();
          },
          onHttpError: (e) {
            if ((e.response?.statusCode ?? 0) >= 400 && e.request?.uri == _uri) _refused = true;
          },
          onWebResourceError: (e) {
            if (!(e.isForMainFrame ?? true) || _gone) return;
            // The web view's own error page "finishes" next.
            _refused = true;
            _events.onFailed();
          },
        ),
      );
  }

  final UiHtvsSurfaceEvents _events;
  late final WebViewController _controller;
  Uri? _uri;
  bool _refused = false, _there = false, _gone = false;

  /// The page itself (or a place within it), as opposed to somewhere a link leads.
  bool _own(Uri? to) {
    if (to == null) return false;
    final from = _uri;
    if (from == null) return to.scheme == 'about' || to.scheme == 'data';
    // The server may add or drop the last slash.
    String bare(Uri u) => u.removeFragment().toString().replaceFirst(RegExp(r'/+$'), '');
    return bare(to) == bare(from);
  }

  @override
  Widget view() => WebViewWidget(
    controller: _controller,
    // The page is moved by scrolling, so its scroll wins over a list it sits in.
    gestureRecognizers: {Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new)},
  );

  @override
  Future<void> loadUri(Uri uri) {
    _uri = uri;
    _refused = _there = false;
    return _controller.loadRequest(uri);
  }

  @override
  Future<void> loadHtml(String html) {
    _uri = null;
    _refused = _there = false;
    return _controller.loadHtmlString(html);
  }

  @override
  Future<void> tell(Object? data) {
    // A line or paragraph separator, and "</", are data in JSON but not in every script.
    final json = jsonEncode(data).replaceAll('<', r'\u003c').replaceAll(String.fromCharCode(0x2028), r'\u2028').replaceAll(String.fromCharCode(0x2029), r'\u2029');
    return _controller.runJavaScript('window.dispatchEvent(new MessageEvent("message",{data:$json}))');
  }

  @override
  void dispose() {
    _gone = true;
    // A page with music would play on until the web view is collected.
    _controller.loadRequest(Uri.parse('about:blank'));
  }
}

import 'package:flutter/widgets.dart';

import '../theme/theme.dart';

/// Where the reader is between the story's panels: 0 on the lead, 1 when the first step is centred in
/// the reading area, 1.5 halfway to the second. [anchors] are the scroll distances at which each panel
/// is reached, in order; [at] is the distance scrolled now.
double uiStoryPosition(List<double> anchors, double at) {
  final last = anchors.length - 1;
  if (last < 1 || at <= anchors[0]) return 0;
  for (var i = 1; i <= last; i++) {
    if (at < anchors[i]) return i - 1 + (at - anchors[i - 1]) / (anchors[i] - anchors[i - 1]);
  }
  return last.toDouble();
}

/// `ui-scroll-story` (0.131.0): words that scroll past a visual that stays put, so one picture (a phone,
/// a product, a video) can change as the reader moves through what is said about it. Put it inside a
/// vertical scroll view.
///
/// - [lead] is the opening panel, [visual] is what stays, every entry of [steps] is one panel of words.
/// - From [breakpoint] wide the words and the visual share the width, the visual pinned at the end side
///   ([visualAtStart] swaps them). Below that the lead comes first, then the visual pins to the top and
///   the steps pass in the space under it, behind the page background.
/// - [onProgress] reports the position between panels as it changes: 0 on the lead, 1 on the first
///   step, 1.5 halfway to the second. [onStepChanged] is that rounded; [step] scrolls there when it
///   changes (at once under reduced motion).
///
/// Nothing moves by itself, so there is nothing to switch off for reduced motion.
class UiScrollStory extends StatefulWidget {
  const UiScrollStory({
    super.key,
    required this.lead,
    required this.visual,
    required this.steps,
    this.step = 0,
    this.onStepChanged,
    this.onProgress,
    this.visualAtStart = false,
    this.pinTop = 0,
    this.visualFraction = .56,
    this.breakpoint = 960,
  });

  final Widget lead;
  final Widget visual;
  final List<Widget> steps;

  /// The panel being read: 0 is the lead, 1 the first step.
  final int step;
  final ValueChanged<int>? onStepChanged;
  final ValueChanged<double>? onProgress;

  /// The visual on the leading side when the two share the width (the web `visualSide="start"`).
  final bool visualAtStart;

  /// Room for a bar over the top of the scroll view (the web `--ui-scroll-story-top`).
  final double pinTop;

  /// How much of the scroll view the pinned visual takes when narrow (the web `--ui-scroll-story-visual`).
  final double visualFraction;
  final double breakpoint;

  @override
  State<UiScrollStory> createState() => _UiScrollStoryState();
}

class _UiScrollStoryState extends State<UiScrollStory> {
  final _root = GlobalKey();
  final _lead = GlobalKey();
  late List<GlobalKey> _steps = _keys();
  ScrollPosition? _position;
  bool _wide = false;
  double _last = -1;

  /// The viewport height the panels were last built for.
  double _built = 0;

  List<GlobalKey> _keys() => [for (final _ in widget.steps) GlobalKey()];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = Scrollable.maybeOf(context, axis: Axis.vertical)?.position;
    if (next == _position) return;
    _position?.removeListener(_measure);
    _position = next?..addListener(_measure);
  }

  @override
  void didUpdateWidget(UiScrollStory old) {
    super.didUpdateWidget(old);
    if (old.steps.length != widget.steps.length) _steps = _keys();
    if (old.step != widget.step && widget.step != _last.round()) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(widget.step));
    }
  }

  @override
  void dispose() {
    _position?.removeListener(_measure);
    super.dispose();
  }

  /// The scroll view's height; the window's until the scroll view has been laid out once.
  double get _viewport {
    final p = _position;
    return p != null && p.hasViewportDimension ? p.viewportDimension : MediaQuery.sizeOf(context).height;
  }
  double get _visualHeight => _wide ? _viewport - widget.pinTop : _viewport * widget.visualFraction;

  /// How far [box]'s top is below the top of the scroll view.
  double? _top(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    final view = _position?.context.storageContext.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize || view is! RenderBox) return null;
    return box.localToGlobal(Offset.zero, ancestor: view).dy;
  }

  /// How far each panel is from being reached: negative once it has been passed. The lead is reached
  /// when the story's top is at the pin line, a step when it is centred in the reading area.
  List<double>? _distances() {
    final top = _top(_root);
    if (top == null) return null;
    final from = _wide ? widget.pinTop : widget.pinTop + _visualHeight;
    final line = (from + _viewport) / 2;
    final out = [top - widget.pinTop];
    for (final key in _steps) {
      final at = _top(key);
      if (at == null) return null;
      final d = at + (key.currentContext!.findRenderObject()! as RenderBox).size.height / 2 - line;
      // Never closer than a pixel to the panel before, so the position always moves forward.
      out.add(d > out.last + 1 ? d : out.last + 1);
    }
    return out;
  }

  void _measure() {
    if (!mounted) return;
    if (_viewport != _built) setState(() {});
    final anchors = _distances();
    if (anchors == null) return;
    final at = uiStoryPosition(anchors, 0);
    if (at == _last) return;
    final step = at.round(), before = _last.round();
    _last = at;
    widget.onProgress?.call(at);
    if (step != before && !(before == -1 && step == widget.step)) widget.onStepChanged?.call(step);
  }

  void _goTo(int i) {
    final position = _position, anchors = mounted ? _distances() : null;
    if (position == null || anchors == null || i < 0 || i >= anchors.length) return;
    final to = (position.pixels + anchors[i]).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (MediaQuery.disableAnimationsOf(context)) {
      position.jumpTo(to);
    } else {
      position.animateTo(to, duration: const Duration(milliseconds: 500), curve: Curves.easeInOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return LayoutBuilder(builder: (context, box) {
      _wide = box.maxWidth >= widget.breakpoint;
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
      final view = _built = _viewport, tall = view - widget.pinTop, visual = _visualHeight;
      final gap = t.space12;
      final column = _wide ? (box.maxWidth - gap) / 2 : box.maxWidth;
      Widget panel(Widget child, double height, {Key? key}) => ConstrainedBox(
            key: key,
            constraints: BoxConstraints(minHeight: height),
            child: Align(alignment: AlignmentDirectional.centerStart, heightFactor: 1, child: child),
          );
      final words = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        panel(widget.lead, _wide ? tall : 0, key: _lead),
        if (!_wide) SizedBox(height: visual),
        for (final (i, s) in widget.steps.indexed) ...[
          // A little scrolling between one step and the next, so the visual has room to change.
          if (i > 0 && !_wide) SizedBox(height: view * .36),
          panel(Padding(padding: EdgeInsets.symmetric(vertical: _wide ? 0 : t.space6), child: s), _wide ? tall : tall - visual, key: _steps[i]),
        ],
      ]);
      return Stack(key: _root, children: [
        Padding(
          padding: EdgeInsetsDirectional.only(
            start: _wide && widget.visualAtStart ? column + gap : 0,
            end: _wide && !widget.visualAtStart ? column + gap : 0,
          ),
          child: words,
        ),
        PositionedDirectional(
          top: 0,
          bottom: 0,
          start: _wide && !widget.visualAtStart ? null : 0,
          end: _wide && widget.visualAtStart ? null : 0,
          width: _wide ? column : null,
          child: Flow(
            clipBehavior: Clip.none,
            delegate: _PinDelegate(this, visual, repaint: _position),
            children: [
              ColoredBox(
                color: _wide ? t.bg.withValues(alpha: 0) : t.bg,
                child: Padding(padding: EdgeInsets.symmetric(vertical: _wide ? t.space6 : t.space3), child: widget.visual),
              ),
            ],
          ),
        ),
      ]);
    });
  }
}

/// Paints the visual at the pin line while the story passes it, without rebuilding on scroll.
class _PinDelegate extends FlowDelegate {
  _PinDelegate(this.story, this.height, {super.repaint});
  final _UiScrollStoryState story;
  final double height;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints.tightFor(width: constraints.maxWidth, height: height);

  @override
  void paintChildren(FlowPaintingContext context) {
    final start = story._wide ? 0.0 : (story._lead.currentContext?.findRenderObject() as RenderBox?)?.size.height ?? 0;
    final end = context.size.height - height;
    final pinned = story.widget.pinTop - (story._top(story._root) ?? 0);
    final y = end <= start ? start : pinned.clamp(start, end);
    context.paintChild(0, transform: Matrix4.translationValues(0, y, 0));
  }

  @override
  bool shouldRepaint(_PinDelegate old) => true;
}

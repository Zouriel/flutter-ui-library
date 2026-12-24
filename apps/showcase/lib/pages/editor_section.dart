import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';

/// The pieces of a canvas editor together (0.132.0).
class EditorSection extends StatelessWidget {
  const EditorSection({super.key});

  @override
  Widget build(BuildContext context) => const DocSection(
        name: 'Editor',
        widget: 'UiFloatingToolbar · UiToolRail',
        summary: 'The pieces of a canvas editor together (0.132.0). UiFloatingToolbar holds the selected object\'s few actions: it stands '
            'beside the frame (avoid), level with the object, or above or below the object when there is no room, stays inside its bounds, '
            'and steps out of the way while quiet; what does not fit goes under More with its label. UiToolRail is the row or column of '
            'tools, icon and name, on its own small surface; the tools it has no room for go under More. The properties panel is '
            'UiFloatingPanel at a side with a heading; the strip is UiScrubber with fit and thumbnails. Zoom in: the handles, the points '
            'and the lines keep their size. Double-tap the star to edit its points in place.',
        demo: EditorShellDemo(),
        code: "UiToolRail(label: 'Tools', tools: tools, more: more, value: tool, onSelect: pick)\n\n"
            "UiFloatingToolbar(\n  label: 'Photo',\n  anchor: anchor,\n  avoid: frame,\n  bounds: free,\n  gapAbove: 40,\n  quiet: dragging,\n  items: [\n"
            "    UiToolbarItem(label: 'Duplicate', child: UiIconButton(...)),\n    UiToolbarItem(label: 'Delete', group: true, child: UiIconButton(...)),\n  ],\n)\n\n"
            "UiFloatingPanel(\n  placement: UiFloatingPanelPlacement.right,\n  heading: 'Photo',\n  collapsible: true, resizable: true, stretch: true,\n  size: width,\n  onSizeChanged: (v) => setState(() => width = v),\n  onClose: close,\n  child: properties,\n)",
        api: [
          ApiRow('UiFloatingToolbar(label, items)', 'String, List<UiToolbarItem>', 'A name for screen readers, and the controls. Put it in a Stack.'),
          ApiRow('anchor', 'Rect?', "What it sits by, in the Stack's px (uiRotatedBounds for a turned box); null hides it."),
          ApiRow('avoid', 'Rect?', 'The frame around the design. With room beside it, the bar stands there, level with the anchor, on the side the anchor is nearer to.'),
          ApiRow('orientation', 'Axis?', 'Null: a column beside avoid when it fits, else a row.'),
          ApiRow('bounds', 'Rect?', 'The area it stays inside; null is the Stack.'),
          ApiRow('below', 'bool', 'Try under the anchor first.', def: 'false'),
          ApiRow('gap / gapAbove / margin', 'double', 'Px to the anchor, above it (room for a rotate knob), and to the bounds.', def: '12 / gap / 8'),
          ApiRow('quiet', 'bool', "Out of sight and out of the pointer's way during a gesture; back 120 ms after it ends.", def: 'false'),
          ApiRow('moveTo(rect) / side / vertical', 'UiFloatingToolbarState', 'Follow a drag without a rebuild (the next anchor takes over again); where it ended up.'),
          ApiRow('UiToolbarItem(label, child, group, keepOpen)', 'class', 'One control. Its label shows beside it under More; group puts a divider before it; keepOpen keeps More open when it is pressed.'),
          ApiRow('UiToolRail(label, tools, more)', 'List<UiTool>', 'The tools, and the ones that always live under More.'),
          ApiRow('value', 'String?', 'The tool in use. The rail reports a press and never changes it.'),
          ApiRow('orientation / floating', 'Axis / bool', 'Which way it runs; whether it has a raised surface of its own.', def: 'vertical / true'),
          ApiRow('moreLabel', 'String?', "The More button's name, on both.", def: 'UiStrings.more'),
        ],
        callbacks: [ApiRow('UiToolRail.onSelect', 'ValueChanged<UiTool>?', 'A tool was pressed, in the rail or under More.')],
        shapes: 'class UiTool {\n  String id, label; List<List> icon;\n  bool disabled, group;\n  String? shortcut;\n  bool toggle;     // false: it only acts, with no pressed state\n'
            '  String? anchor;  // a guided tour anchor\n}\nuiPlaceToolbar(anchor, size, bounds, ...) // where a bar goes, as (offset, side)',
      );
}

enum _Kind { photo, text, star, dot }

class _Thing {
  const _Thing(this.name, this.kind, this.box);
  final String name;
  final _Kind kind;
  final UiBox box;
}

/// A stage that zooms, with the transform box or the path editor on it, the toolbar by the selection, the tool rail, the
/// properties panel and the strip of moments.
class EditorShellDemo extends StatefulWidget {
  const EditorShellDemo({super.key});

  @override
  State<EditorShellDemo> createState() => _EditorShellDemoState();
}

class _EditorShellDemoState extends State<EditorShellDemo> {
  static const _frame = Size(300, 460);
  static const _picture = AssetImage('assets/demo/sunset.jpg');
  static const _tools = [
    UiTool(id: 'text', label: 'Text', icon: HugeIcons.strokeRoundedTextFont, shortcut: 'T'),
    UiTool(id: 'shape', label: 'Shape', icon: HugeIcons.strokeRoundedShapes, shortcut: 'R'),
    UiTool(id: 'photo', label: 'Photo', icon: HugeIcons.strokeRoundedImage01),
    UiTool(id: 'draw', label: 'Draw', icon: HugeIcons.strokeRoundedPencilEdit01, shortcut: 'P'),
    UiTool(id: 'count', label: 'Countdown', icon: HugeIcons.strokeRoundedTimer01),
    UiTool(id: 'music', label: 'Music', icon: HugeIcons.strokeRoundedMusicNote01, group: true),
    UiTool(id: 'layers', label: 'Layers', icon: HugeIcons.strokeRoundedLayers01),
  ];
  static const _more = [
    UiTool(id: 'map', label: 'Location', icon: HugeIcons.strokeRoundedLocation01),
    UiTool(id: 'style', label: 'Colours', icon: HugeIcons.strokeRoundedPaintBrush01),
  ];

  final List<_Thing> _things = [
    const _Thing('Photo', _Kind.photo, UiBox(x: 30, y: 40, w: 240, h: 150)),
    const _Thing('Names', _Kind.text, UiBox(x: 50, y: 220, w: 200, h: 44)),
    const _Thing('Star', _Kind.star, UiBox(x: 40, y: 310, w: 90, h: 90, rotate: 18)),
    const _Thing('Dot', _Kind.dot, UiBox(x: 210, y: 350, w: 6, h: 6)),
  ];
  int _selected = 1;
  double _zoomKey = 0;
  Offset _focus = const Offset(150, 242);
  String? _tool = 'text';
  bool _busy = false, _shaping = false, _folded = false;
  bool? _panel;
  double _size = 240, _at = 600;
  List<UiPathItem> _star = [
    UiPathItem(id: 'star', contours: [starContour(0, 0, 90, 90, 5, 0.45)]),
  ];
  List<UiPathItem>? _live;

  _Thing get _current => _things[_selected];

  void _select(int i) => setState(() {
        _selected = i;
        _shaping = false;
        final b = _current.box;
        _focus = Offset(b.x + b.w / 2, b.y + b.h / 2);
      });

  void _change(UiBox box) => setState(() => _things[_selected] = _Thing(_current.name, _current.kind, box));

  void _shape() => setState(() => _shaping = _current.kind == _Kind.star && !_shaping);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, c) {
        final t = context.ui;
        final narrow = c.maxWidth < 640;
        final open = _panel ?? !narrow;
        final room = Size(c.maxWidth, 640);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
          Wrap(spacing: t.space2, runSpacing: t.space2, children: [
            UiSegmented<double>(
              label: 'Zoom',
              size: UiSize.sm,
              value: _zoomKey,
              onChanged: (v) => setState(() => _zoomKey = v),
              options: const [
                UiSegmentedOption(value: 0, label: 'Fit'),
                UiSegmentedOption(value: 0.5, label: '50%'),
                UiSegmentedOption(value: 1, label: '100%'),
                UiSegmentedOption(value: 3, label: '300%'),
                UiSegmentedOption(value: 8, label: '800%'),
              ],
            ),
            UiSegmented<int>(
              label: 'Object',
              size: UiSize.sm,
              value: _selected,
              onChanged: _select,
              options: [for (var i = 0; i < _things.length; i++) UiSegmentedOption(value: i, label: _things[i].name)],
            ),
            if (!open) UiButton(label: 'Properties', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _panel = true)),
          ]),
          Container(
            height: room.height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: t.surfaceSubtle, borderRadius: BorderRadius.circular(context.uiTheme.radius())),
            foregroundDecoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(context.uiTheme.radius())),
            child: _stage(context, room, narrow, open),
          ),
        ]);
      });

  Widget _stage(BuildContext context, Size room, bool narrow, bool open) {
    final t = context.ui;
    final touch = uiTouchPlatform(context);
    final z = _zoomKey == 0 ? math.min(1.0, (room.height - (narrow ? 190 : 120)) / _frame.height) : _zoomKey;
    // Fitted, the design is in the middle; zoomed, the selected object is, where it was when it was chosen.
    final at = z > 1 ? _focus : _frame.center(Offset.zero);
    final pan = Offset((room.width / 2 - at.dx * z).roundToDouble(), ((room.height - (narrow ? 130 : 52)) / 2 - at.dy * z).roundToDouble());
    final b = _current.box;
    // The overlays lie over the whole stage, so nothing of them is out of reach beside the design.
    final placed = b.copyWith(x: b.x + pan.dx / z, y: b.y + pan.dy / z);
    UiBox back(UiBox v) => v.copyWith(x: v.x - pan.dx / z, y: v.y - pan.dy / z);
    final bounds = uiRotatedBounds(b.rect, b.rotate);
    final right = open ? (_folded ? 280 : _size) + 16 : 0;
    Widget field(String label, double v, UiBox Function(double) to, {String? name}) => UiNumberInput(
          label: label,
          semanticLabel: name,
          size: UiSize.sm,
          steppers: false,
          precision: 0,
          value: v.round(),
          onChanged: (n) => n == null ? null : _change(to(n.toDouble())),
        );
    UiToolbarItem action(String label, List<List<dynamic>> icon, {bool group = false, VoidCallback? onPressed}) =>
        UiToolbarItem(label: label, group: group, child: UiTooltip(message: label, child: UiIconButton(icon: UiIcon(icon, size: 17, strokeWidth: 1.7), label: label, onPressed: onPressed ?? () {})));

    return Stack(children: [
      Positioned(
        left: pan.dx,
        top: pan.dy,
        width: _frame.width,
        height: _frame.height,
        child: Transform.scale(
          scale: z,
          alignment: Alignment.topLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(color: t.surface, boxShadow: t.shadow1),
            child: ClipRect(
              child: Stack(children: [
                for (var i = 0; i < _things.length; i++)
                  Positioned.fromRect(
                    rect: _things[i].box.rect,
                    child: Transform.rotate(
                      angle: _things[i].box.rotate * math.pi / 180,
                      child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => _select(i), child: _drawn(t, _things[i])),
                    ),
                  ),
              ]),
            ),
          ),
        ),
      ),
      if (_shaping)
        Positioned.fill(
          child: UiPathEditor(
            label: 'Star outline',
            box: placed,
            scale: z,
            width: 90,
            height: 90 * b.h / b.w,
            mode: UiPathEditorMode.points,
            items: _star,
            selectedId: 'star',
            onItemsPreview: (v) => setState(() => _live = v),
            onItemsChanged: (v) => setState(() {
              _star = v;
              _live = null;
            }),
            onEmptyTap: (_) => _shape(),
          ),
        )
      else
        UiTransformBox(
          box: placed,
          scale: z,
          showSize: true,
          label: _current.name,
          minSize: 2,
          onTransformStart: (_) => setState(() => _busy = true),
          onTransform: (v) => _change(back(v)),
          onTransformEnd: (v) {
            _busy = false;
            _change(back(v));
          },
          onActivate: _shape,
        ),
      Positioned(
        left: narrow ? 8 : 12,
        right: narrow ? 8 : null,
        top: narrow ? null : 12,
        bottom: narrow ? 60 : 64,
        child: Align(
          alignment: Alignment.topCenter,
          widthFactor: narrow ? null : 1,
          heightFactor: narrow ? 1 : null,
          child: UiToolRail(
            label: 'Tools',
            tools: _tools,
            more: _more,
            value: _tool,
            orientation: narrow ? Axis.horizontal : Axis.vertical,
            onSelect: (v) => setState(() => _tool = _tool == v.id ? null : v.id),
          ),
        ),
      ),
      UiFloatingToolbar(
        label: _current.name,
        anchor: Rect.fromLTWH(pan.dx + bounds.left * z, pan.dy + bounds.top * z, bounds.width * z, bounds.height * z),
        avoid: pan & _frame * z,
        bounds: narrow ? Rect.fromLTWH(0, 0, room.width, room.height - 126) : Rect.fromLTRB(86, 0, room.width - right, room.height - 56),
        gapAbove: touch ? 70 : 40,
        quiet: _busy,
        items: [
          action('Duplicate', HugeIcons.strokeRoundedCopy01),
          action('Send back', HugeIcons.strokeRoundedLayerSendBackward),
          action('Animate', HugeIcons.strokeRoundedSparkles, group: true),
          if (_current.kind == _Kind.star) action(_shaping ? 'Done' : 'Edit points', HugeIcons.strokeRoundedPencilEdit01, onPressed: _shape),
          action('Delete', HugeIcons.strokeRoundedDelete02, group: true),
        ],
      ),
      if (open)
        UiFloatingPanel(
          placement: narrow ? UiFloatingPanelPlacement.bottom : UiFloatingPanelPlacement.right,
          heading: _current.name,
          collapsible: true,
          collapsed: _folded,
          onCollapsedChanged: (v) => setState(() => _folded = v),
          onClose: () => setState(() => _panel = false),
          resizable: true,
          flush: true,
          stretch: !narrow,
          margin: 12,
          insets: EdgeInsets.only(bottom: narrow ? 140 : 64),
          size: _size,
          onSizeChanged: (v) => setState(() => _size = v),
          minSize: narrow ? 120 : 220,
          maxSize: 380,
          child: Column(children: [
            UiPanelSection(
              title: 'Position',
              titleCase: UiTitleCase.sentence,
              tip: 'Measured from the top left of the design.',
              child: Row(spacing: t.space2, children: [
                Expanded(child: field('X', b.x, (n) => b.copyWith(x: n))),
                Expanded(child: field('Y', b.y, (n) => b.copyWith(y: n))),
              ]),
            ),
            UiPanelSection(
              title: 'Size',
              titleCase: UiTitleCase.sentence,
              divider: false,
              child: Row(spacing: t.space2, children: [
                Expanded(child: field('W', b.w, (n) => b.copyWith(w: math.max(2, n)), name: 'Width')),
                Expanded(child: field('H', b.h, (n) => b.copyWith(h: math.max(2, n)), name: 'Height')),
              ]),
            ),
          ]),
        ),
      Positioned(
        left: 12,
        right: 12,
        bottom: 12,
        height: 40,
        child: UiScrubber(
          fit: true,
          length: 2400,
          thumbnails: const [_picture, _picture, _picture, _picture, _picture, _picture, null, _picture],
          lanes: const [UiScrubberLane(start: 0, end: 1500), UiScrubberLane(start: 500, end: 2100, selected: true)],
          value: _at,
          onChanged: (v) => setState(() => _at = v),
          label: 'Moment',
          valueText: '${_at.round()} of 2400',
        ),
      ),
    ]);
  }

  Widget _drawn(UiTokens t, _Thing thing) => switch (thing.kind) {
        _Kind.photo => const Image(image: _picture, fit: BoxFit.cover),
        _Kind.text => Center(child: Text('Aisha & Omar', softWrap: false, overflow: TextOverflow.visible, style: TextStyle(fontFamily: t.fontDisplay, fontSize: 24, height: 1, color: t.text))),
        _Kind.dot => DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, color: t.danger)),
        _Kind.star => CustomPaint(painter: _StarPainter((_live ?? _star).first.contours, t.secondary)),
      };
}

class _StarPainter extends CustomPainter {
  const _StarPainter(this.contours, this.color);
  final List<UiPathContour> contours;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 90);
    canvas.drawPath(uiContoursPath(contours), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.contours != contours || old.color != color;
}

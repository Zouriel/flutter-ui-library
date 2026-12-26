import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../theme/theme.dart';
import 'photo_card.dart';

/// The web's `--ui-space-5`, which the Flutter tokens don't carry.
const double _space5 = 20;

/// Room for a focus ring around the row's cards.
const double _ring = 8;

/// How a [UiPhotoGrid] lays its cards out.
enum UiPhotoGridVariant { row, bento, columns, mosaic }

/// How wide a card is in a [UiPhotoGrid]'s swipe row (the web's `itemWidth="44%"` or `"160px"`).
@immutable
class UiPhotoGridItemWidth {
  /// Out of 100, of the grid's own width.
  const UiPhotoGridItemWidth.percent(double this.percent) : px = null;
  const UiPhotoGridItemWidth.px(double this.px) : percent = null;

  final double? percent;
  final double? px;

  /// The width in a grid [available] wide: never wider than it, and 72% of it when the value makes no sense
  /// (zero, negative or not a number).
  double resolve(double available) {
    final value = px ?? percent! / 100 * available;
    final asked = px ?? percent!;
    return asked.isFinite && asked > 0 ? math.min(value, available) : available * 0.72;
  }

  @override
  bool operator ==(Object other) => other is UiPhotoGridItemWidth && other.percent == percent && other.px == px;
  @override
  int get hashCode => Object.hash(percent, px);
}

/// `ui-photo-grid`: lays out [UiPhotoCard]s, or any cards, as a list a screen reader can name ([label]).
///
/// - [UiPhotoGridVariant.row]: a sideways swipe row on phones (each card [itemWidth] wide, snapping), three columns
///   from a 768 wide screen.
/// - [UiPhotoGridVariant.columns]: the same row on phones, [columns] equal columns from 768.
/// - [UiPhotoGridVariant.bento]: two columns on phones (`xl`, `lg`, `md` and a last `sm` full width), six from 768,
///   where `sm` spans 2, `md` 3, `lg` 4 and `xl` all 6.
/// - [UiPhotoGridVariant.mosaic]: a tall feature, two tiles beside it and a wide fourth one under them, on two fixed
///   rows from 900. On phones two columns, the first and the fourth full width.
///
/// The swipe row starts and ends in line with the page and shows its cards out to the screen's edge: [gutter] is the
/// side padding of the page around it. A card reached with the keyboard comes fully into view.
///
/// ```dart
/// UiPhotoGrid(
///   variant: UiPhotoGridVariant.columns,
///   columns: 3,
///   itemWidth: const UiPhotoGridItemWidth.percent(44),
///   label: 'Beach weddings',
///   children: [for (final d in designs) UiPhotoCard(size: UiPhotoCardSize.tall, title: d.name, image: d.cover, onTap: () => open(d))],
/// )
/// ```
class UiPhotoGrid extends StatelessWidget {
  const UiPhotoGrid({
    super.key,
    required this.children,
    this.variant = UiPhotoGridVariant.row,
    this.columns = 4,
    this.label,
    this.itemWidth = const UiPhotoGridItemWidth.percent(72),
    this.gutter = _space5,
  }) : assert(columns >= 2 && columns <= 4);

  final List<Widget> children;
  final UiPhotoGridVariant variant;

  /// [UiPhotoGridVariant.columns]: how many from 768 (2, 3 or 4).
  final int columns;

  /// The list's name for a screen reader, e.g. the words of the heading above it.
  final String? label;

  /// How wide each card is in the swipe row.
  final UiPhotoGridItemWidth itemWidth;

  /// The page's side padding (the web's `--ui-page-gutter`): how far past its own edges the swipe row is drawn.
  final double gutter;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final screen = MediaQuery.sizeOf(context).width;
    final wide = screen >= 768;
    final swipes = !wide && (variant == UiPhotoGridVariant.row || variant == UiPhotoGridVariant.columns);
    if (swipes) return _SwipeRow(grid: this);

    final spans = <_Span>[];
    var tracks = const <double>[1, 1];
    var gap = t.space3;
    var rows = const <double>[];
    switch (variant) {
      case UiPhotoGridVariant.row || UiPhotoGridVariant.columns:
        tracks = List.filled(variant == UiPhotoGridVariant.row ? 3 : columns, 1);
        gap = _space5;
        spans.addAll([for (final _ in children) const _Span(1)]);
      case UiPhotoGridVariant.bento:
        if (wide) tracks = List.filled(6, 1);
        for (var i = 0; i < children.length; i++) {
          final child = children[i];
          final size = child is UiPhotoCard ? child.size : null;
          spans.add(_Span(switch (size) {
            UiPhotoCardSize.xl => wide ? 6 : 2,
            UiPhotoCardSize.lg => wide ? 4 : 2,
            UiPhotoCardSize.md => wide ? 3 : 2,
            UiPhotoCardSize.sm => wide || i == children.length - 1 ? 2 : 1,
            _ => 1,
          }));
        }
      case UiPhotoGridVariant.mosaic:
        if (screen >= 900) {
          tracks = const [1.35, 1, 1];
          rows = const [280, 300];
          gap = _space5;
          spans.addAll([for (var i = 0; i < children.length; i++) i == 0 ? const _Span(1, rows: 2) : _Span(i == 3 ? 2 : 1)]);
        } else {
          spans.addAll([for (var i = 0; i < children.length; i++) _Span(i == 0 || i == 3 ? 2 : 1)]);
        }
    }
    return _list(_Cells(tracks: tracks, gap: gap, spans: spans, rowHeights: rows, children: [for (final c in children) _item(c)]));
  }

  Widget _list(Widget child) => Semantics(container: true, explicitChildNodes: true, role: SemanticsRole.list, label: label, child: child);

  static Widget _item(Widget child) => Semantics(container: true, role: SemanticsRole.listItem, child: child);
}

/// The phones' row: as tall as its tallest card, snapping to the start of a card.
class _SwipeRow extends StatefulWidget {
  const _SwipeRow({required this.grid});
  final UiPhotoGrid grid;

  @override
  State<_SwipeRow> createState() => _SwipeRowState();
}

class _SwipeRowState extends State<_SwipeRow> {
  final _scroll = ScrollController();

  /// From one card's start to the next. The physics ask for it: a scrollable keeps its first physics while their type
  /// stays the same.
  double _step = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Focus travel scrolls a card just into view, then the row snaps to the nearest card, which can push it back out.
  /// So a card reached with the keyboard that isn't fully in view goes to the row's start.
  void _reveal(int index, double width, double step) {
    if (FocusManager.instance.highlightMode != FocusHighlightMode.traditional) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final p = _scroll.position;
      final start = index * step;
      final snap = _SnapPhysics.nearest(p.pixels, step, p);
      if (start >= snap - 1 && start + width <= snap + p.viewportDimension + 1) return;
      final to = start.clamp(p.minScrollExtent, p.maxScrollExtent);
      if (context.uiAnimate) {
        _scroll.animateTo(to, duration: context.ui.motionBase, curve: context.ui.easeStandard);
      } else {
        _scroll.jumpTo(to);
      }
    });
    SchedulerBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final grid = widget.grid;
    final gap = context.ui.space3;
    return Padding(
      // The web's row keeps this much under it.
      padding: EdgeInsets.only(bottom: context.ui.space1),
      child: LayoutBuilder(builder: (context, box) {
        final width = grid.itemWidth.resolve(box.maxWidth);
        final step = _step = width + gap;
        return ClipRect(
          clipper: _Bleed(grid.gutter),
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: _SnapPhysics(() => _step),
            child: grid._list(_Cells(
              tracks: List.filled(grid.children.length, 1),
              trackWidth: width,
              gap: gap,
              spans: [for (final _ in grid.children) const _Span(1)],
              children: [
                for (final (i, child) in grid.children.indexed)
                  Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    includeSemantics: false,
                    onFocusChange: (focused) => focused ? _reveal(i, width, step) : null,
                    child: UiPhotoGrid._item(child),
                  ),
              ],
            )),
          ),
        );
      }),
    );
  }
}

/// Lets the row draw into the page's side padding, and a focus ring above and below the cards.
class _Bleed extends CustomClipper<Rect> {
  const _Bleed(this.gutter);
  final double gutter;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-gutter, -_ring, size.width + gutter, size.height + _ring);

  @override
  bool shouldReclip(_Bleed oldClipper) => oldClipper.gutter != gutter;
}

/// Comes to rest with a card at the row's start, or at the row's end.
class _SnapPhysics extends ScrollPhysics {
  const _SnapPhysics(this.step, {super.parent});
  final double Function() step;

  @override
  _SnapPhysics applyTo(ScrollPhysics? ancestor) => _SnapPhysics(step, parent: buildParent(ancestor));

  /// The resting place closest to [pixels].
  static double nearest(double pixels, double step, ScrollMetrics p) {
    final max = p.maxScrollExtent;
    final at = ((pixels / step).round() * step).clamp(p.minScrollExtent, max);
    return (max - pixels).abs() < (at - pixels).abs() ? max : at;
  }

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final step = this.step();
    if (position.outOfRange || step <= 0) return super.createBallisticSimulation(position, velocity);
    final tolerance = toleranceFor(position);
    var target = nearest(position.pixels + velocity * 0.2, step, position);
    // A flick always moves on by a card, however short it was.
    if (velocity.abs() > tolerance.velocity) {
      final next = velocity > 0 ? ((position.pixels + 1) / step).ceil() : ((position.pixels - 1) / step).floor();
      final by = (next * step).clamp(position.minScrollExtent, position.maxScrollExtent);
      target = velocity > 0 ? math.max(target, by) : math.min(target, by);
    }
    if ((target - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, target, velocity, tolerance: tolerance);
  }

  @override
  bool get allowImplicitScrolling => false;
}

/// How many columns and rows a cell takes.
@immutable
class _Span {
  const _Span(this.columns, {this.rows = 1});
  final int columns;
  final int rows;

  @override
  bool operator ==(Object other) => other is _Span && other.columns == columns && other.rows == rows;
  @override
  int get hashCode => Object.hash(columns, rows);
}

/// A small CSS grid: weighted columns (or columns [trackWidth] wide), cells that span, placed in order, every cell as
/// tall as its row. It lays its cells out twice instead of asking for their intrinsic height, which a card shaped by
/// its own width can't give.
class _Cells extends MultiChildRenderObjectWidget {
  const _Cells({required this.tracks, required this.gap, required this.spans, this.rowHeights = const [], this.trackWidth, super.children});

  final List<double> tracks;
  final double gap;
  final List<_Span> spans;

  /// Fixed heights of the first rows; the others are as tall as their tallest cell.
  final List<double> rowHeights;
  final double? trackWidth;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderCells(this, Directionality.of(context));

  @override
  void updateRenderObject(BuildContext context, _RenderCells renderObject) => renderObject.update(this, Directionality.of(context));
}

class _CellData extends ContainerBoxParentData<RenderBox> {}

class _RenderCells extends RenderBox with ContainerRenderObjectMixin<RenderBox, _CellData>, RenderBoxContainerDefaultsMixin<RenderBox, _CellData> {
  _RenderCells(this._grid, this._direction);

  _Cells _grid;
  TextDirection _direction;

  void update(_Cells grid, TextDirection direction) {
    final same = _direction == direction &&
        grid.gap == _grid.gap &&
        grid.trackWidth == _grid.trackWidth &&
        listEquals(grid.tracks, _grid.tracks) &&
        listEquals(grid.spans, _grid.spans) &&
        listEquals(grid.rowHeights, _grid.rowHeights);
    _grid = grid;
    _direction = direction;
    if (!same) markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _CellData) child.parentData = _CellData();
  }

  /// Where each cell goes: its first column and row, filling rows in order around the cells that span down.
  List<(int, int)> _places() {
    final columns = _grid.tracks.length;
    final taken = <(int, int)>{};
    final out = <(int, int)>[];
    var column = 0, row = 0;
    for (final span in _grid.spans) {
      bool free() => column + span.columns <= columns && [for (var c = 0; c < span.columns; c++) (column + c, row)].every((at) => !taken.contains(at));
      while (!free()) {
        if (++column >= columns) {
          column = 0;
          row++;
        }
      }
      out.add((column, row));
      for (var c = 0; c < span.columns; c++) {
        for (var r = 0; r < span.rows; r++) {
          taken.add((column + c, row + r));
        }
      }
    }
    return out;
  }

  Size _arrange(BoxConstraints constraints, {required bool dry}) {
    if (childCount == 0) return constraints.constrain(Size.zero);
    final n = _grid.tracks.length, gap = _grid.gap;
    final total = _grid.tracks.fold(0.0, (a, b) => a + b);
    final width = _grid.trackWidth != null ? _grid.trackWidth! * n + gap * (n - 1) : constraints.maxWidth;
    assert(width.isFinite, 'UiPhotoGrid needs a bounded width');
    final free = math.max(0.0, width - gap * (n - 1));
    final widths = [for (final track in _grid.tracks) _grid.trackWidth ?? free * track / total];
    double span(List<double> sizes, int from, int count) => sizes.skip(from).take(count).fold(0.0, (a, b) => a + b) + gap * (count - 1);

    final places = _places();
    final rows = [for (var i = 0; i < places.length; i++) places[i].$2 + _grid.spans[i].rows].reduce(math.max);
    final heights = [for (var r = 0; r < rows; r++) r < _grid.rowHeights.length ? _grid.rowHeights[r] : 0.0];
    final cells = getChildrenAsList();
    for (final (i, cell) in cells.indexed) {
      final (column, row) = places[i];
      if (row < _grid.rowHeights.length) continue;
      final box = BoxConstraints.tightFor(width: span(widths, column, _grid.spans[i].columns));
      if (!dry) cell.layout(box, parentUsesSize: true);
      heights[row] = math.max(heights[row], dry ? cell.getDryLayout(box).height : cell.size.height);
    }
    final size = Size(width, span(heights, 0, rows));
    if (!dry) {
      for (final (i, cell) in cells.indexed) {
        final (column, row) = places[i];
        final w = span(widths, column, _grid.spans[i].columns);
        final h = span(heights, row, _grid.spans[i].rows);
        cell.layout(BoxConstraints.tightFor(width: w, height: h), parentUsesSize: true);
        final x = column == 0 ? 0.0 : span(widths, 0, column) + gap;
        final y = row == 0 ? 0.0 : span(heights, 0, row) + gap;
        (cell.parentData! as _CellData).offset = Offset(_direction == TextDirection.rtl ? width - x - w : x, y);
      }
    }
    return constraints.constrain(size);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => _arrange(constraints, dry: true);

  @override
  void performLayout() => size = _arrange(constraints, dry: false);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) => defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) => defaultPaint(context, offset);
}

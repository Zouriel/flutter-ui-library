import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../forms/choice/roving.dart';
import '../forms/choice/slider.dart';
import '../forms/text/number_input.dart';

/// One Tab stop for a toolbar's buttons, with the arrow keys, Home and End moving between them (WAI-ARIA toolbar).
/// Fields, number inputs, sliders, segments and radio groups use the arrows themselves, so they keep a Tab stop of their own.
class UiRovingGroup extends StatefulWidget {
  const UiRovingGroup({super.key, required this.axis, required this.child});

  final Axis axis;
  final Widget child;

  @override
  State<UiRovingGroup> createState() => _UiRovingGroupState();
}

bool _ownsArrows(FocusNode node) {
  final c = node.context;
  if (c == null) return false;
  return c.findAncestorWidgetOfExactType<EditableText>() != null ||
      c.findAncestorStateOfType<UiRovingFocus<StatefulWidget>>() != null ||
      c.findAncestorWidgetOfExactType<UiSlider>() != null ||
      c.findAncestorWidgetOfExactType<UiNumberInput>() != null;
}

class _UiRovingGroupState extends State<UiRovingGroup> {
  final FocusNode _node = FocusNode(debugLabel: 'UiRovingGroup', canRequestFocus: false, skipTraversal: true);
  late final _RovingPolicy _policy = _RovingPolicy();

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  List<FocusNode> get _items {
    final nodes = [for (final n in _node.traversalDescendants) if (!_ownsArrows(n)) n];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    nodes.sort((a, b) => widget.axis == Axis.vertical
        ? a.rect.center.dy.compareTo(b.rect.center.dy)
        : (rtl ? b.rect.center.dx.compareTo(a.rect.center.dx) : a.rect.center.dx.compareTo(b.rect.center.dx)));
    return nodes;
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final hw = HardwareKeyboard.instance;
    if (hw.isAltPressed || hw.isControlPressed || hw.isMetaPressed) return KeyEventResult.ignored;
    final items = _items;
    final at = items.indexWhere((n) => n.hasPrimaryFocus);
    if (at < 0) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final horizontal = widget.axis == Axis.horizontal;
    final next = horizontal ? (rtl ? LogicalKeyboardKey.arrowLeft : LogicalKeyboardKey.arrowRight) : LogicalKeyboardKey.arrowDown;
    final previous = horizontal ? (rtl ? LogicalKeyboardKey.arrowRight : LogicalKeyboardKey.arrowLeft) : LogicalKeyboardKey.arrowUp;
    final int to;
    if (e.logicalKey == next) {
      to = (at + 1) % items.length;
    } else if (e.logicalKey == previous) {
      to = (at - 1 + items.length) % items.length;
    } else if (e.logicalKey == LogicalKeyboardKey.home) {
      to = 0;
    } else if (e.logicalKey == LogicalKeyboardKey.end) {
      to = items.length - 1;
    } else {
      return KeyEventResult.ignored;
    }
    items[to].requestFocus();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => FocusTraversalGroup(
        policy: _policy,
        child: Focus(focusNode: _node, onKeyEvent: _key, child: widget.child),
      );
}

/// Leaves one of the group's buttons in the Tab order: the one with focus, or the last that had it.
// ignore: must_be_immutable, it remembers which button Tab comes back to
class _RovingPolicy extends ReadingOrderTraversalPolicy {
  FocusNode? _last;

  @override
  Iterable<FocusNode> sortDescendants(Iterable<FocusNode> descendants, FocusNode currentNode) {
    final all = super.sortDescendants(descendants, currentNode).toList();
    final items = [for (final n in all) if (n.canRequestFocus && !n.skipTraversal && !_ownsArrows(n)) n];
    if (items.contains(currentNode)) _last = currentNode;
    if (!items.contains(_last)) _last = items.firstOrNull;
    // Whatever isn't a button of ours (fields, group nodes) stays as it was.
    return [for (final n in all) if (!items.contains(n) || n == _last) n];
  }
}

import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';
import 'media_page.dart' show DemoArt;

// Sections added to the Data and Feedback pages by the navdata port. Kept in their own file so the
// pages' other sections stay untouched.

/// Data display: table, list, tree, tree table, accordion, stat card, description list, timeline,
/// code block, link and kbd.
List<Widget> navdataDataSections() => const [
      _TableSection(),
      _ListSection(),
      _TreeSection(),
      _TreeTableSection(),
      _AccordionSection(),
      _StatCardSection(),
      _DescriptionListSection(),
      _TimelineSection(),
      _CodeBlockSection(),
      _LinkKbdSection(),
    ];

/// Feedback: progress circle, meter, empty state, result.
List<Widget> navdataFeedbackSections() => const [
      _ProgressCircleSection(),
      _MeterSection(),
      _EmptyStateSection(),
      _ResultSection(),
    ];

typedef _Member = Map<String, Object?>;

/// An empty cell shows a dash (as on the web) rather than a blank.
String _orDash(Object? v, _Member _) => v == null ? '\u2014' : '$v';

class _TableSection extends StatefulWidget {
  const _TableSection();
  @override
  State<_TableSection> createState() => _TableSectionState();
}

class _TableSectionState extends State<_TableSection> {
  List<_Member> _rows = [
    {'name': 'Aminath Shareef', 'role': 'Owner', 'seats': 12},
    {'name': 'ali zahir', 'role': 'Editor', 'seats': 3},
    {'name': 'Item 10', 'role': 'Viewer', 'seats': null},
    {'name': 'Item 9', 'role': 'Viewer', 'seats': 1},
  ];
  int _selected = 0;
  String? _last;
  String? _opened;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Table',
      widget: 'UiTable<T>',
      summary: 'A data table with tap-to-sort headers, optional row selection and per-row actions. Sorting cycles ascending, descending, unsorted; numbers compare as numbers, text naturally and case-insensitively ("Item 9" before "Item 10"), and empty cells go last. Selection is tracked by row identity and forgets rows that leave data; the header box shows "some" for a partial selection. Row actions are real buttons that can be off per row and named per row. With no rows it shows emptyText. On a narrow screen the table keeps its natural width and scrolls sideways. onRowActivate (0.87.0) makes each row open something: a tap anywhere on the row (but not on its selection box or row actions, which keep their own taps), or Enter or Space on it. The first cell is the row\'s one focus stop and button, with the focus ring round its text, named by rowLabel (else the cell\'s text); rows show the hover background and a pointer.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiTable<_Member>(
          selectable: true,
          onSelectionChanged: (rows) => setState(() => _selected = rows.length),
          columns: const [
            UiColumn(key: 'name', header: 'Name', sortable: true),
            UiColumn(key: 'role', header: 'Role', sortable: true),
            UiColumn(key: 'seats', header: 'Seats', sortable: true, align: UiColumnAlign.end, format: _orDash),
          ],
          data: _rows,
          actions: [
            UiRowAction(label: 'Edit', run: (r) => setState(() => _last = 'Edit ${r['name']}'), semanticLabel: (r) => 'Edit ${r['name']}'),
            UiRowAction(
              label: 'Remove',
              disabled: (r) => r['role'] == 'Owner',
              run: (r) => setState(() {
                _rows = [..._rows]..remove(r);
                _last = 'Removed ${r['name']}';
              }),
            ),
          ],
        ),
        UiText('$_selected selected${_last == null ? '' : ' · $_last'}', variant: UiTextVariant.caption),
        // Rows that open: a tap anywhere on the row, or Enter / Space on its first cell.
        UiTable<_Member>(
          columns: const [
            UiColumn(key: 'name', header: 'Case'),
            UiColumn(key: 'role', header: 'Status', nowrap: true),
          ],
          data: const [
            {'name': 'Land lease renewal, Hithadhoo', 'role': 'In review'},
            {'name': 'Building permit, Feydhoo', 'role': 'Approved'},
          ],
          rowLabel: (r) => 'Open ${r['name']}',
          onRowActivate: (r) => setState(() => _opened = '${r['name']}'),
          actions: [UiRowAction(label: 'Assign', run: (r) => setState(() => _opened = 'Assign (not opened): ${r['name']}'))],
        ),
        UiText(_opened == null ? 'Tap a row, or Tab to one and press Enter.' : 'Opened: $_opened', variant: UiTextVariant.caption),
        const UiTable<_Member>(columns: [UiColumn(key: 'name', header: 'Name'), UiColumn(key: 'role', header: 'Role')], data: [], emptyText: 'No members yet'),
        // Many columns in a box too narrow for them all: long headings wrap, the status stays on one line (nowrap) and
        // names keep at least 144 wide (minWidth). On a phone the table scrolls instead.
        const UiTable<_Member>(
          selectable: true,
          columns: [
            UiColumn(key: 'name', header: 'Guest', minWidth: 144),
            UiColumn(key: 'status', header: 'Status', nowrap: true),
            UiColumn(key: 'rsvp', header: 'RSVP', nowrap: true),
            UiColumn(key: 'count', header: 'How many guests? (including you)'),
            UiColumn(key: 'meal', header: 'Meal preference'),
            UiColumn(key: 'arrival', header: 'Arrival time'),
            UiColumn(key: 'note', header: 'A note for the host'),
          ],
          data: [
            {'name': 'Hassan Ibrahim', 'status': 'Not sent yet', 'rsvp': 'No reply yet', 'count': '-', 'meal': '-', 'arrival': '-', 'note': '-'},
            {'name': 'Mariyam Naseer Abdulla Didi', 'status': 'Opened', 'rsvp': 'Coming', 'count': '3', 'meal': 'Fish', 'arrival': '7:30 pm', 'note': 'Running a little late'},
            {'name': 'Aminath Shareef', 'status': 'Sent', 'rsvp': 'Maybe', 'count': '2', 'meal': 'Vegetarian', 'arrival': '-', 'note': '-'},
          ],
        ),
      ]),
      code: "UiTable<Map<String, Object?>>(\n  onRowActivate: (row) => open(row['id']),\n  rowLabel: (row) => 'Open \${row['name']}',\n  selectable: true,\n  columns: [\n    UiColumn(key: 'name', header: 'Name', sortable: true),\n    UiColumn(key: 'seats', header: 'Seats', sortable: true, align: UiColumnAlign.end, format: (v, _) => v == null ? '\\u2014' : '\$v'),\n  ],\n  data: rows,\n  actions: [UiRowAction(label: 'Edit', run: edit)],\n  onSelectionChanged: (rows) => setState(() => picked = rows),\n)",
      api: const [
        ApiRow('columns', 'List<UiColumn<T>>', 'key, header, sortable, align, value (reader), format; nowrap keeps a column on one line, minWidth is the width it never goes under. Long headings wrap.'),
        ApiRow('data', 'List<T>', 'Rows; maps are read by column key.'),
        ApiRow('selectable', 'bool', 'Adds a checkbox column.', def: 'false'),
        ApiRow('actions', 'List<UiRowAction<T>>', 'label, run, disabled(row), semanticLabel(row). space2 apart at the row end.'),
        ApiRow('UiRowActions', 'widget: children, align (start / end)', 'For a table you build yourself: a row\'s buttons space2 apart at the end, wrapping when narrow.'),
        ApiRow('emptyText', 'String', 'Shown with no rows.', def: "'No data'"),
        ApiRow('onSelectionChanged', 'ValueChanged<List<T>>?', 'The selected rows after each change.'),
        ApiRow('onRowActivate', 'ValueChanged<T>?', 'A row was opened (tap on the row, Enter or Space). Non-null makes rows activatable (0.87.0, the web activatable + rowActivate).'),
        ApiRow('rowLabel', 'String Function(T)?', 'An activatable row\'s accessible name ("Open Aminath Ali"); null: its first cell\'s text.'),
      ],
    );
  }
}

class _ListSection extends StatefulWidget {
  const _ListSection();
  @override
  State<_ListSection> createState() => _ListSectionState();
}

class _ListSectionState extends State<_ListSection> {
  int _sel = 1;

  @override
  Widget build(BuildContext context) {
    final names = ['Aminath Shareef', 'Ali Zahir', 'Hawwa Nashidha'];
    final roles = ['Owner', 'Editor', 'Viewer'];
    return DocSection(
      name: 'List',
      widget: 'UiList · UiListItem',
      summary: 'Rows with optional leading and trailing widgets (trailing in the muted colour), announced as a list. With onTap a row is a button, 48dp tall on touch, with an inset focus ring; selected tints it and is announced; enabled: false fades it. bordered draws a rounded border with rules between rows.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space3, children: [
        UiList(bordered: true, children: [
          for (var i = 0; i < 3; i++)
            UiListItem(
              leading: const UiIcon(HugeIcons.strokeRoundedUserCircle),
              trailing: Text(roles[i]),
              selected: _sel == i,
              enabled: i != 2,
              onTap: () => setState(() => _sel = i),
              child: Text(names[i]),
            ),
        ]),
        const UiList(bordered: true, children: [
          UiListItem(
            title: 'Your photos by Studio Reef',
            hint: 'A cover thumbnail in the leading slot: UiAvatar with square and dimension. 312 photos, no account needed.',
            hintWrap: true,
            leading: UiAvatar(name: 'Studio Reef', image: DemoArt(Color(0xFFF6C08A), Color(0xFF7C3B4C)), square: true, dimension: 72),
          ),
        ]),
        UiList(bordered: true, children: [
          UiListItem(
            title: 'Feed photos',
            hint: '3 of 6 selected for the album feed',
            leading: const UiIcon(HugeIcons.strokeRoundedImage01),
            trailing: const UiIcon(HugeIcons.strokeRoundedArrowRight01, size: 16),
            onTap: () {},
          ),
          UiListItem(
            title: 'Colours',
            hint: 'Reply pages & QR table card — long hints ellipsize on one line',
            leading: const UiIcon(HugeIcons.strokeRoundedPaintBoard),
            trailing: const UiIcon(HugeIcons.strokeRoundedArrowRight01, size: 16),
            onTap: () {},
          ),
        ]),
      ]),
      code: "UiList(bordered: true, children: [\n  UiListItem(\n    title: 'Feed photos',\n    hint: '3 of 6 selected',\n    leading: UiIcon(HugeIcons.strokeRoundedImage01),\n    onTap: open,\n  ),\n])",
      api: const [
        ApiRow('UiList.bordered', 'bool', 'Border and row rules.', def: 'false'),
        ApiRow('title / hint', 'String?', 'Structured medium title and muted single-line ellipsized hint.'),
        ApiRow('hintWrap', 'bool', 'The whole hint on as many lines as it needs (0.140.0).', def: 'false'),
        ApiRow('child / leading / trailing', 'Widget?', 'Row content (child optional when title is set).'),
        ApiRow('onTap', 'VoidCallback?', 'Makes the row a button.'),
        ApiRow('selected', 'bool', 'Tinted and announced.', def: 'false'),
        ApiRow('enabled', 'bool', 'Fades and ignores taps when false.', def: 'true'),
      ],
    );
  }
}

const _files = [
  UiTreeNode(label: 'src', value: 'src', icon: HugeIcons.strokeRoundedFolder01, children: [
    UiTreeNode(label: 'app.dart', value: 'app', icon: HugeIcons.strokeRoundedFile01),
    UiTreeNode(label: 'widgets', value: 'widgets', icon: HugeIcons.strokeRoundedFolder01, children: [
      UiTreeNode(label: 'button.dart', value: 'button', icon: HugeIcons.strokeRoundedFile01),
      UiTreeNode(label: 'card.dart', value: 'card', icon: HugeIcons.strokeRoundedFile01),
    ]),
  ]),
  UiTreeNode(label: 'test', value: 'test', icon: HugeIcons.strokeRoundedFolder01, children: [
    UiTreeNode(label: 'app_test.dart', value: 'app_test', icon: HugeIcons.strokeRoundedFile01),
  ]),
  UiTreeNode(label: 'README.md', value: 'readme', icon: HugeIcons.strokeRoundedFile01),
];

class _TreeSection extends StatefulWidget {
  const _TreeSection();
  @override
  State<_TreeSection> createState() => _TreeSectionState();
}

const _layerStart = [
  UiTreeNode(label: 'Names', value: 'names', icon: HugeIcons.strokeRoundedText),
  UiTreeNode(label: 'Photo group', value: 'photos', icon: HugeIcons.strokeRoundedLayers01, children: [
    UiTreeNode(label: 'Couple photo', value: 'photo', icon: HugeIcons.strokeRoundedImage01),
    UiTreeNode(label: 'Frame', value: 'frame', icon: HugeIcons.strokeRoundedSquare),
  ]),
  UiTreeNode(label: 'Empty group', value: 'empty', icon: HugeIcons.strokeRoundedLayers01, container: true),
  UiTreeNode(label: 'Background', value: 'bg', icon: HugeIcons.strokeRoundedSquare),
];

/// Takes [m.value] out of [nodes] and puts it back at [m.index] under [m.parent]: what an app does
/// with UiTree.onMove.
List<UiTreeNode> applyTreeMove(List<UiTreeNode> nodes, UiTreeMove m) {
  UiTreeNode? taken;
  List<UiTreeNode> without(List<UiTreeNode> list) {
    final out = <UiTreeNode>[];
    for (final n in list) {
      if (n.value == m.value) {
        taken = n;
      } else {
        out.add(UiTreeNode(label: n.label, value: n.value, icon: n.icon, muted: n.muted, container: n.container, children: without(n.children)));
      }
    }
    return out;
  }

  final rest = without(nodes);
  final node = taken;
  if (node == null) return nodes;
  List<UiTreeNode> insert(List<UiTreeNode> list) => [
        for (final n in list)
          UiTreeNode(
            label: n.label,
            value: n.value,
            icon: n.icon,
            muted: n.muted,
            container: n.container,
            children: n.value == m.parent ? ([...n.children]..insert(m.index, node)) : insert(n.children),
          ),
      ];
  return m.parent == null ? ([...rest]..insert(m.index, node)) : insert(rest);
}

class _TreeSectionState extends State<_TreeSection> {
  String? _sel = 'app';
  // Layers demo.
  List<UiTreeNode> _layers = _layerStart;
  final Set<String> _hidden = {'bg'};
  final Set<String> _locked = {'bg'};
  List<String> _layerSel = ['names'];
  String? _layerLast = 'names';
  Set<String> _layerOpen = {'photos'};
  String _lastMove = 'none';
  String? _activated;

  List<UiTreeNode> _withMuted(List<UiTreeNode> list) => [
        for (final n in list)
          UiTreeNode(label: n.label, value: n.value, icon: n.icon, container: n.container, muted: _hidden.contains(n.value), children: _withMuted(n.children)),
      ];

  void _toggleIn(Set<String> set, String v) => setState(() => set.contains(v) ? set.remove(v) : set.add(v));

  void _renameLayer(String value, String label) {
    List<UiTreeNode> rename(List<UiTreeNode> list) => [
          for (final n in list)
            UiTreeNode(
              label: n.value == value ? label : n.label,
              value: n.value,
              icon: n.icon,
              muted: n.muted,
              container: n.container,
              children: rename(n.children),
            ),
        ];
    setState(() => _layers = rename(_layers));
  }

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Tree',
        widget: 'UiTree',
        summary: 'An expandable hierarchy. A tap on a row selects it; a tap on the chevron opens or closes it without selecting. Rows are read with their level and position, expanded and selected state, and offer expand/collapse actions to screen readers. Keyboard: one tab stop; Up/Down, Home/End move; Right opens then enters; Left closes then goes to the parent; Enter/Space select; * opens every sibling; typing a letter jumps to the next item starting with it. '
            'expanded + onExpandedChanged let the app hold the open nodes (to open the ancestors of a node it selects). For a layers panel (second demo): muted draws a label dimmed (a hidden layer); multiple makes selectedValues the selection (a tap selects one, Ctrl/Cmd-tap toggles, Shift-tap selects the visible range from the last tap, Space toggles; onSelect still reports each tapped node); trailingBuilder puts controls at the end of each row, and taps on them never select the row; reorderable lets a mouse or pen drag rows (after 4px) and touch long-press then drag, with a line where the row will land or an outline when it goes into a node with children or a container, never into itself or its descendants; Alt+Up/Down moves the focused node among its siblings. The tree calls onMove (move value to child number index of parent, null for the top level, counted after taking it out) and the app moves the node. A double tap on a label or F2 always calls onActivate; with renamable it also opens an in-place editor and onRename reports a committed changed label.',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space2, children: [
          UiTree(label: 'Files', nodes: _files, selected: _sel, initiallyExpanded: const {'src'}, onSelect: (n) => setState(() => _sel = n.value)),
          UiText('Selected: ${_sel ?? 'nothing'}', variant: UiTextVariant.caption),
          SizedBox(height: context.ui.space4),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: context.ui.border), borderRadius: BorderRadius.circular(context.uiTheme.radius())),
                child: Padding(
                  padding: EdgeInsets.all(context.ui.space2),
                  child: UiTree(
                    label: 'Layers',
                    nodes: _withMuted(_layers),
                    multiple: true,
                    reorderable: true,
                    renamable: true,
                    selected: _layerLast,
                    onSelect: (n) => setState(() => _layerLast = n.value),
                    selectedValues: _layerSel,
                    onSelectedValuesChanged: (v) => setState(() => _layerSel = v),
                    expanded: _layerOpen,
                    onExpandedChanged: (v) => setState(() => _layerOpen = v),
                    onMove: (m) => setState(() {
                      _layers = applyTreeMove(_layers, m);
                      if (m.parent != null) _layerOpen = {..._layerOpen, m.parent!};
                      _lastMove = '${m.value} to ${m.parent ?? 'top'} #${m.index}';
                    }),
                    onActivate: (n) => setState(() => _activated = n.label),
                    onRename: _renameLayer,
                    trailingBuilder: (context, n) => Row(mainAxisSize: MainAxisSize.min, children: [
                      UiIconButton(
                        size: UiSize.sm,
                        icon: UiIcon(_hidden.contains(n.value) ? HugeIcons.strokeRoundedViewOffSlash : HugeIcons.strokeRoundedView),
                        label: '${_hidden.contains(n.value) ? 'Show' : 'Hide'} ${n.label}',
                        onPressed: () => _toggleIn(_hidden, n.value),
                      ),
                      UiIconButton(
                        size: UiSize.sm,
                        icon: UiIcon(_locked.contains(n.value) ? HugeIcons.strokeRoundedSquareLock02 : HugeIcons.strokeRoundedSquareUnlock02),
                        label: '${_locked.contains(n.value) ? 'Unlock' : 'Lock'} ${n.label}',
                        onPressed: () => _toggleIn(_locked, n.value),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
          UiText('Selected: ${_layerSel.isEmpty ? 'nothing' : _layerSel.join(', ')} · last moved: $_lastMove · activated: ${_activated ?? 'nothing'}', variant: UiTextVariant.caption),
        ]),
        code: "UiTree(\n  label: 'Layers',\n  nodes: layers,\n  renamable: true,\n  onRename: (value, label) => setState(() => renameLayer(value, label)),\n)",
        api: const [
          ApiRow('nodes', 'List<UiTreeNode>', 'label, value, icon, children.'),
          ApiRow('selected', 'String?', 'Value of the selected node.'),
          ApiRow('onSelect', 'ValueChanged<UiTreeNode>?', 'A node was chosen.'),
          ApiRow('label', 'String?', 'Accessible name.'),
          ApiRow('initiallyExpanded', 'Set<String>', 'Values open at first.', def: '{}'),
          ApiRow('expanded / onExpandedChanged', 'Set<String>? / ValueChanged<Set<String>>?', 'Open nodes held by the app; null keeps them inside the tree.'),
          ApiRow('multiple', 'bool', 'Select several: tap, Ctrl/Cmd-tap toggles, Shift-tap a range, Space toggles.', def: 'false'),
          ApiRow('selectedValues / onSelectedValuesChanged', 'List<String> / ValueChanged<List<String>>?', 'The selection with multiple, in tree order.', def: '[]'),
          ApiRow('trailingBuilder', 'Widget? Function(BuildContext, UiTreeNode)?', 'Controls at the end of each row; their taps do not select it.'),
          ApiRow('reorderable / onMove', 'bool / ValueChanged<UiTreeMove>?', 'Drag (mouse, pen; long-press on touch) and Alt+Up/Down to move nodes.', def: 'false'),
          ApiRow('onActivate', 'ValueChanged<UiTreeNode>?', 'Double tap on a label, or F2 (e.g. rename).'),
          ApiRow('renamable / onRename', 'bool / void Function(String, String)?', 'Edit in place after double tap or F2; reports value and a non-empty changed label.', def: 'false'),
          ApiRow('UiTreeNode.muted / container', 'bool', 'Dimmed label (hidden layer) / takes dropped children with none yet.', def: 'false'),
        ],
      );
}

class _TreeTableSection extends StatelessWidget {
  const _TreeTableSection();

  @override
  Widget build(BuildContext context) => const DocSection(
        name: 'Tree table',
        widget: 'UiTreeTable',
        summary: 'A table whose first column is an expandable tree. Parent rows have a chevron button ("Expand Q1", with its expanded state) that shows their children indented below. Scrolls sideways on narrow screens.',
        demo: UiTreeTable(
          firstHeader: 'Period',
          initiallyExpanded: {'q1'},
          columns: [
            UiTreeTableColumn(key: 'revenue', header: 'Revenue', align: UiColumnAlign.end),
            UiTreeTableColumn(key: 'orders', header: 'Orders', align: UiColumnAlign.end),
          ],
          rows: [
            UiTreeTableRow(label: 'Q1', value: 'q1', data: {'revenue': '32,400', 'orders': 410}, children: [
              UiTreeTableRow(label: 'January', value: 'jan', data: {'revenue': '10,100', 'orders': 120}),
              UiTreeTableRow(label: 'February', value: 'feb', data: {'revenue': '9,800', 'orders': 131}),
              UiTreeTableRow(label: 'March', value: 'mar', data: {'revenue': '12,500', 'orders': 159}),
            ]),
            UiTreeTableRow(label: 'Q2', value: 'q2', data: {'revenue': '41,000', 'orders': 502}, children: [
              UiTreeTableRow(label: 'April', value: 'apr', data: {'revenue': '13,000', 'orders': 160}),
            ]),
          ],
        ),
        code: "UiTreeTable(\n  columns: [UiTreeTableColumn(key: 'revenue', header: 'Revenue', align: UiColumnAlign.end)],\n  rows: [\n    UiTreeTableRow(label: 'Q1', value: 'q1', data: {'revenue': '32,400'}, children: [...]),\n  ],\n)",
        api: [
          ApiRow('rows', 'List<UiTreeTableRow>', 'label, value, data (by column key), children.'),
          ApiRow('columns', 'List<UiTreeTableColumn>', 'key, header, align.'),
          ApiRow('firstHeader', 'String', 'Header of the tree column.', def: "'Name'"),
          ApiRow('initiallyExpanded', 'Set<String>', 'Rows open at first.', def: '{}'),
        ],
      );
}

class _AccordionSection extends StatelessWidget {
  const _AccordionSection();

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Accordion',
        widget: 'UiAccordion · UiAccordionItem',
        summary: 'Titled panels that open and close. Opening one closes the others unless multiple. The title row is a heading and an expandable button (48dp on touch); a closed panel is hidden from screen readers and focus. An item on its own toggles itself.',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: const [
          UiAccordion(initiallyOpen: {0}, children: [
            UiAccordionItem(title: 'What ships with the library?', child: Text('Components, 14 themes, the form engine and the file viewers.')),
            UiAccordionItem(title: 'Does it use Material?', child: Text('No. It builds on the widgets layer, so it looks like this design everywhere.')),
            UiAccordionItem(title: 'Can I change the radius?', child: Text('Yes, with UiConfig(radius: false).')),
          ]),
          UiAccordion(multiple: true, children: [
            UiAccordionItem(title: 'Multiple: first', child: Text('Stays open when you open the second.')),
            UiAccordionItem(title: 'Multiple: second', child: Text('Both can be open.')),
          ]),
        ]),
        code: "UiAccordion(multiple: false, initiallyOpen: {0}, children: [\n  UiAccordionItem(title: 'Shipping', child: Text('Ships in 2 days.')),\n  UiAccordionItem(title: 'Returns', child: Text('30 days.')),\n])",
        api: const [
          ApiRow('children', 'List<UiAccordionItem>', 'title and child.'),
          ApiRow('multiple', 'bool', 'Allow several open at once.', def: 'false'),
          ApiRow('initiallyOpen', 'Set<int>', 'Open at first.', def: '{}'),
          ApiRow('onChanged', 'ValueChanged<Set<int>>?', 'The open set after each toggle.'),
        ],
      );
}

class _StatCardSection extends StatelessWidget {
  const _StatCardSection();

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Stat card',
      widget: 'UiStatCard',
      summary: 'A KPI tile: label, a large value, an optional delta with a drawn up or down marker (green up, red down; the direction is also spoken) and an optional icon. Read by screen readers as one sentence. glass and radius follow UiConfig.',
      demo: DocGrid(minWidth: 170, minColumns: 2, maxColumns: 3, gap: t.space3, equalHeight: true, children: const [
        UiStatCard(label: 'Revenue', value: r'$48.2k', delta: '12.5%', icon: UiIcon(HugeIcons.strokeRoundedDollar01)),
        UiStatCard(label: 'Churn', value: '2.1%', delta: '0.4%', trend: UiTrend.down),
        UiStatCard(label: 'Active users', value: '1,204'),
      ]),
      code: "UiStatCard(label: 'Revenue', value: r'\$48.2k', delta: '12.5%', icon: UiIcon(HugeIcons.strokeRoundedDollar01))\nUiStatCard(label: 'Churn', value: '2.1%', delta: '0.4%', trend: UiTrend.down)",
      api: const [
        ApiRow('label / value', 'String', 'What is measured, and its value.'),
        ApiRow('delta', 'String?', 'The change, e.g. "12%".'),
        ApiRow('trend', 'UiTrend', 'up (green) or down (red).', def: 'up'),
        ApiRow('icon', 'Widget?', 'Corner icon, muted.'),
        ApiRow('glass / radius', 'bool?', 'Default to UiConfig.'),
      ],
    );
  }
}

class _DescriptionListSection extends StatelessWidget {
  const _DescriptionListSection();

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Description list',
        widget: 'UiDescriptionList',
        summary: 'Key/value pairs. row puts the term in a 140px column beside the detail and stacks on a very narrow width (stackBelow); stacked puts it above. Each pair is read together.',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: const [
          UiDescriptionList(items: [
            UiDescriptionItem(term: 'Status', detail: 'Active'),
            UiDescriptionItem(term: 'Plan', detail: 'Studio, billed yearly'),
            UiDescriptionItem(term: 'Renews', detail: '14 March 2027'),
          ]),
          UiDescriptionList(layout: UiDescriptionLayout.stacked, items: [UiDescriptionItem(term: 'Stacked term', detail: 'The detail sits below.')]),
        ]),
        code: "UiDescriptionList(items: [\n  UiDescriptionItem(term: 'Status', detail: 'Active'),\n  UiDescriptionItem(term: 'Plan', detail: 'Studio'),\n])",
        api: const [
          ApiRow('items', 'List<UiDescriptionItem>', 'term and detail.'),
          ApiRow('layout', 'UiDescriptionLayout', 'row or stacked.', def: 'row'),
          ApiRow('termWidth', 'double', 'Term column width in row layout.', def: '140'),
          ApiRow('stackBelow', 'double', 'Row layout stacks below this width.', def: '300'),
        ],
      );
}

class _TimelineSection extends StatelessWidget {
  const _TimelineSection();

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Timeline',
        widget: 'UiTimeline',
        summary: 'A vertical sequence of events joined by a line, read as a list. Each event has a tone-coloured dot, or with an icon a 20px marker; a title with optional meta (usually a time) and a description. Markers carry a ring in ringColor so the line breaks around them; set it to the colour behind the timeline. In a flow give items a state: done (as without one), current (read as the current step, with a halo) or upcoming (muted, with a hollow dot).',
        demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space6, children: [UiTimeline(ringColor: context.ui.surfaceSubtle, items: const [
          UiTimelineItem(title: 'Order placed', meta: '09:12', description: 'Two items, paid by card'),
          UiTimelineItem(title: 'Payment confirmed', meta: '09:13', tone: UiStatus.success, icon: HugeIcons.strokeRoundedTick02),
          UiTimelineItem(title: 'Address check', meta: '10:40', tone: UiStatus.warning, description: 'Waiting on the courier'),
          UiTimelineItem(title: 'Delivered', tone: UiStatus.neutral),
        ]),
          UiTimeline(ringColor: context.ui.surfaceSubtle, items: const [
            UiTimelineItem(title: 'Request sent', meta: '09:12', state: UiTimelineItemState.done),
            UiTimelineItem(title: 'Nurse assigned', meta: '09:20', description: 'Aminath Hassan, RN', state: UiTimelineItemState.done),
            UiTimelineItem(title: 'On the way', meta: 'Now', state: UiTimelineItemState.current),
            UiTimelineItem(title: 'Visit', state: UiTimelineItemState.upcoming),
          ]),
        ]),
        code: "UiTimeline(items: [\n  UiTimelineItem(title: 'Order placed', meta: '09:12'),\n  UiTimelineItem(title: 'Paid', tone: UiStatus.success, icon: HugeIcons.strokeRoundedTick02),\n])",
        api: const [
          ApiRow('items', 'List<UiTimelineItem>', 'title, description, meta, tone, icon, state (UiTimelineItemState: done, current, upcoming).'),
          ApiRow('ringColor', 'Color?', 'Ring around the markers.', def: 'surface'),
        ],
      );
}

class _CodeBlockSection extends StatelessWidget {
  const _CodeBlockSection();

  @override
  Widget build(BuildContext context) => const DocSection(
        name: 'Code block',
        widget: 'UiCodeBlock',
        summary: 'A monospace code panel with a language label and a Copy button. Lines keep their breaks and indentation and scroll sideways instead of wrapping. After copying the button says "Copied" for a moment, or "Copy failed" if the clipboard refused; both are announced.',
        demo: UiCodeBlock(language: 'dart', code: "UiButton(\n  label: 'Save',\n  onPressed: save,\n) // a long trailing comment that scrolls sideways rather than wrapping onto the next line"),
        code: "UiCodeBlock(language: 'dart', code: source)",
        api: [
          ApiRow('code', 'String', 'The code; tabs become two spaces.'),
          ApiRow('language', 'String', 'Label in the bar.', def: "'text'"),
          ApiRow('radius', 'bool', 'Rounded corners.', def: 'true'),
        ],
      );
}

class _LinkKbdSection extends StatefulWidget {
  const _LinkKbdSection();
  @override
  State<_LinkKbdSection> createState() => _LinkKbdSectionState();
}

class _LinkKbdSectionState extends State<_LinkKbdSection> {
  String? _opened;
  String _route = '/media';

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Link & kbd',
      widget: 'UiLink · UiKbd',
      summary: 'UiLink is themed link text, underlined at rest so it never relies on colour alone, in primary, muted or plain tone. The app opens the address in onTap; href is reported to accessibility services, and external adds an arrow and tells screen readers it leaves the app. With no onTap, a tap hands href to the UiLinkScope above it (0.87.0): give that your router once and links need no handlers. current marks the page that is open (text colour, semibold, a solid underline, announced as selected); left null, the scope\'s isCurrent decides (never for an external link). UiKbd is a key-cap hint sized from the surrounding text.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: [
        Wrap(spacing: t.space4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          UiLink('Read the docs', href: 'https://example.com/docs', onTap: () => setState(() => _opened = 'docs')),
          UiLink('Muted', tone: UiLinkTone.muted, onTap: () => setState(() => _opened = 'muted')),
          UiLink('GitHub', external: true, href: 'https://github.com', onTap: () => setState(() => _opened = 'GitHub')),
        ]),
        // A pretend router: the scope navigates by setting the route, and marks the link of the route shown.
        UiLinkScope(
          navigate: (href) => setState(() => _route = href),
          isCurrent: (href) => href == _route,
          child: Wrap(spacing: t.space4, children: const [
            UiLink('Home', href: '/'),
            UiLink('Media', href: '/media'),
            UiLink('News', href: '/news'),
          ]),
        ),
        UiText('Route: $_route', variant: UiTextVariant.caption),
        Wrap(spacing: t.space1, runSpacing: t.space1, crossAxisAlignment: WrapCrossAlignment.center, children: const [UiKbd('Ctrl'), UiKbd('Shift'), UiKbd('P'), SizedBox(width: 8), UiText('opens the command palette', variant: UiTextVariant.caption)]),
        UiText(_opened == null ? 'Tap a link.' : 'Would open: $_opened', variant: UiTextVariant.caption),
      ]),
      code: "UiLink('Docs', href: url, onTap: () => launchUrl(Uri.parse(url)))\nUiLink('GitHub', external: true, onTap: openGitHub)\n\n// Once, above the pages: links with an href and no onTap go through it.\nUiLinkScope(\n  navigate: (href) => router.go(href),\n  isCurrent: (href) => router.location == href,\n  child: app,\n)\nUiLink('Media', href: '/media')\nUiKbd('Ctrl')",
      api: const [
        ApiRow('UiLink(label)', 'String', 'Link text.'),
        ApiRow('onTap', 'VoidCallback?', 'Open the address. Null: the href goes to UiLinkScope.navigate (nothing happens without a scope).'),
        ApiRow('href', 'String?', 'Reported to accessibility services; followed through UiLinkScope when there is no onTap.'),
        ApiRow('current', 'bool?', 'The page that is open: current look, selected semantics. Null asks UiLinkScope.isCurrent(href) (0.87.0).'),
        ApiRow('UiLinkScope', 'navigate, isCurrent?, child', 'The app\'s router for library links (UiLink, UiButton / UiIconButton with href). maybeOf(context) finds it. Rebuild it when the route changes.'),
        ApiRow('external', 'bool', 'Arrow marker; says it leaves the app.', def: 'false'),
        ApiRow('tone', 'UiLinkTone', 'primary, muted, plain.', def: 'primary'),
        ApiRow('UiKbd(key)', 'String', 'Key text; semanticLabel for symbols.'),
      ],
    );
  }
}

class _ProgressCircleSection extends StatefulWidget {
  const _ProgressCircleSection();
  @override
  State<_ProgressCircleSection> createState() => _ProgressCircleSectionState();
}

class _ProgressCircleSectionState extends State<_ProgressCircleSection> {
  double _v = 60;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Progress circle',
      widget: 'UiProgressCircle',
      summary: 'The round sibling of the progress bar: determinate when value (0–100) is set, otherwise a turning arc that keeps moving, slower, under reduced motion. showValue writes the percentage in the middle (size 40 or more). Announced with its label and percentage.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space3, children: [
        Row(spacing: t.space4, children: [
          UiProgressCircle(value: _v, size: 56, showValue: true, label: 'Upload'),
          UiProgressCircle(value: _v, tone: UiStatus.success),
          UiProgressCircle(value: _v, tone: UiStatus.danger, size: 28, strokeWidth: 3),
          const UiProgressCircle(label: 'Loading'),
        ]),
        Row(spacing: t.space2, children: [
          UiButton(label: '−10', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _v = (_v - 10).clamp(0, 100))),
          UiButton(label: '+10', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _v = (_v + 10).clamp(0, 100))),
        ]),
      ]),
      code: "UiProgressCircle(value: 60, size: 56, showValue: true, label: 'Upload')\nUiProgressCircle() // indeterminate",
      api: const [
        ApiRow('value', 'double?', '0–100; null for indeterminate.'),
        ApiRow('size / strokeWidth', 'double', 'Diameter and ring width.', def: '40 / 4'),
        ApiRow('tone', 'UiStatus', 'Arc colour.', def: 'primary'),
        ApiRow('showValue', 'bool', 'Percentage in the middle.', def: 'false'),
        ApiRow('label', 'String', 'Accessible name.', def: "'Progress'"),
      ],
    );
  }
}

class _MeterSection extends StatefulWidget {
  const _MeterSection();
  @override
  State<_MeterSection> createState() => _MeterSectionState();
}

class _MeterSectionState extends State<_MeterSection> {
  double _kb = 520;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocSection(
      name: 'Meter',
      widget: 'UiMeter',
      summary: 'A measurement against a budget, such as file size against a limit. Unlike a progress bar it is not a task finishing: it turns warning past warnAt and danger past dangerAt (default max), and says so in its text ("Getting large", "Over the limit"), so colour is never the only signal. A tick marks warnAt.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
        UiMeter(value: _kb, max: 800, warnAt: 600, label: 'Bundle size', valueText: '${_kb.round()} KB of 800 KB'),
        Row(spacing: t.space2, children: [
          UiButton(label: '−100 KB', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _kb = (_kb - 100).clamp(0, 1000))),
          UiButton(label: '+100 KB', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _kb = (_kb + 100).clamp(0, 1000))),
        ]),
      ]),
      code: "UiMeter(value: 520, max: 800, warnAt: 600, label: 'Bundle size', valueText: '520 KB of 800 KB')",
      api: const [
        ApiRow('value', 'double', 'The measurement.'),
        ApiRow('max', 'double', 'The budget.', def: '100'),
        ApiRow('warnAt / dangerAt', 'double?', 'Thresholds; danger defaults to max.'),
        ApiRow('label', 'String?', 'Name, shown and announced.'),
        ApiRow('valueText', 'String?', 'How the value is written.', def: "'value / max'"),
        ApiRow('warnText / dangerText', 'String', 'Status words.', def: "'Getting large' / 'Over the limit'"),
      ],
    );
  }
}

class _EmptyStateSection extends StatelessWidget {
  const _EmptyStateSection();

  @override
  Widget build(BuildContext context) => DocSection(
        name: 'Empty state',
        widget: 'UiEmptyState',
        summary: 'A centred placeholder for empty content: an optional icon, a heading (default "Nothing here yet"), a description and actions that wrap.',
        demo: UiEmptyState(
          icon: const UiIcon(HugeIcons.strokeRoundedInbox),
          heading: 'No messages',
          description: 'When someone writes to you, the conversation shows up here.',
          actions: [
            UiButton(label: 'New message', size: UiSize.sm, onPressed: () {}),
            UiButton(label: 'Refresh', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () {}),
          ],
        ),
        code: "UiEmptyState(\n  icon: UiIcon(HugeIcons.strokeRoundedInbox),\n  heading: 'No messages',\n  description: 'When someone writes to you, it shows up here.',\n  actions: [UiButton(label: 'New message', onPressed: compose)],\n)",
        api: const [
          ApiRow('heading', 'String', 'Title.', def: "'Nothing here yet'"),
          ApiRow('description', 'String?', 'Muted text under it.'),
          ApiRow('icon', 'Widget?', '32px, muted.'),
          ApiRow('actions', 'List<Widget>', 'Buttons below.'),
        ],
      );
}

class _ResultSection extends StatefulWidget {
  const _ResultSection();
  @override
  State<_ResultSection> createState() => _ResultSectionState();
}

class _ResultSectionState extends State<_ResultSection> {
  UiResultStatus _status = UiResultStatus.success;

  static const _copy = {
    UiResultStatus.success: ('Payment received', 'We emailed the receipt to you.'),
    UiResultStatus.error: ('Payment failed', 'Your card was declined. Nothing was charged.'),
    UiResultStatus.info: ('Check your inbox', 'We sent a sign-in link.'),
    UiResultStatus.warning: ('Almost out of space', 'Delete old files to keep uploading.'),
    UiResultStatus.notFound: ('Page not found', 'The page moved or never existed.'),
    UiResultStatus.serverError: ('Something went wrong', 'Try again in a minute.'),
  };

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    final (title, sub) = _copy[_status]!;
    return DocSection(
      name: 'Result',
      widget: 'UiResult',
      summary: 'A full-page outcome: success, error, info, warning, not found (the web 404) or server error (500). A tinted glyph in a circle, a title announced as a heading, a subtitle and actions.',
      demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
        Wrap(spacing: t.space2, runSpacing: t.space2, children: [
          for (final s in UiResultStatus.values)
            UiButton(label: s.name, size: UiSize.sm, variant: s == _status ? UiButtonVariant.primary : UiButtonVariant.outline, onPressed: () => setState(() => _status = s)),
        ]),
        UiResult(status: _status, title: title, subtitle: sub, actions: [UiButton(label: 'Continue', size: UiSize.sm, onPressed: () {})]),
      ]),
      code: "UiResult(\n  status: UiResultStatus.notFound,\n  title: 'Page not found',\n  subtitle: 'The page moved or never existed.',\n  actions: [UiButton(label: 'Go home', onPressed: goHome)],\n)",
      api: const [
        ApiRow('status', 'UiResultStatus', 'success, error, info, warning, notFound, serverError.', def: 'info'),
        ApiRow('title', 'String', 'Heading.'),
        ApiRow('subtitle', 'String?', 'Muted text under it.'),
        ApiRow('actions', 'List<Widget>', 'Buttons below.'),
      ],
    );
  }
}

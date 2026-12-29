import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/map.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';
import 'artsies_sections.dart';

/// A labelled cell for the layout demos.
class _Cell extends StatelessWidget {
  const _Cell(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return Container(
      padding: EdgeInsets.all(t.space2),
      decoration: BoxDecoration(color: t.surfaceRaised, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radiusSm)),
      child: UiText(text, variant: UiTextVariant.caption),
    );
  }
}

class LayoutPage extends StatefulWidget {
  const LayoutPage({super.key});

  @override
  State<LayoutPage> createState() => _LayoutPageState();
}

class _LayoutPageState extends State<LayoutPage> {
  static const _storyNames = ['Ordered', 'Packed', 'On the boat', 'Delivered'];
  int _storyStep = 0;
  double _minCol = 100;
  bool _sectionsOpen = true;
  double _split = 40;
  double _panel = 120;
  bool _drawer = false;
  String _nav = 'Home';
  bool _shellRtl = false;
  bool _chatDrawer = false;
  String _chat = 'Dr Aminath';
  int _screen = 0;
  bool _screensRtl = false;
  bool _accountRail = false;
  bool _accountRtl = false;
  bool _accountReadOnly = true;
  int _accountPresses = 0;
  String _accountPicked = '';

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocPage(
      eyebrow: 'Layout',
      title: 'Layout & grid',
      lead: 'Structural primitives: grid, stack, spacer, container, aspect ratio, scroll area, splitter, resize handle, panel section, the sidebar app shell and its account button.',
      children: [
        DocSection(
          name: 'Floating panel',
          widget: 'UiFloatingPanel',
          summary: 'A raised surface floating over the bottom (or top) of a Stack: the details card over a map. Put it in the Stack directly. Non-modal: it takes no focus and only its own box takes touches, so what is around it stays usable and draggable. It sits 16px in from the edges plus the safe-area insets, up to 480 wide and centred, so it fits a 390px phone with a 16px gutter. With semanticLabel it is a named container. insetEnd (0.44.0) keeps that many px free at its inline end (the left in right-to-left text), so a top-end button such as an SOS FAB never overlaps the card.',
          demo: SizedBox(
            height: 260,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(t.radius),
              child: Stack(children: [
                Positioned.fill(child: ColoredBox(color: t.surfaceSubtle, child: Center(child: UiText('The map', variant: UiTextVariant.caption)))),
                // A top-end round button the card keeps clear of (insetEnd: 64).
                PositionedDirectional(top: t.space4, end: t.space4, child: UiFab(icon: const UiIcon(HugeIcons.strokeRoundedAlert02), label: 'Emergency SOS', tone: UiFabTone.danger, size: UiFabSize.sm, onPressed: () {})),
                UiFloatingPanel(
                  semanticLabel: 'Nurse',
                  placement: UiFloatingPanelPlacement.top,
                  insetEnd: 64,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, spacing: t.space1, children: const [
                    UiText('Aminath Hassan, RN', variant: UiTextVariant.label),
                    UiText('12 min away · Home visits', variant: UiTextVariant.caption),
                  ]),
                ),
              ]),
            ),
          ),
          code: '''Stack(children: [
  UiMap(...),
  UiFloatingPanel(semanticLabel: 'Nurse', child: NurseCard()),
])''',
          api: const [
            ApiRow('child', 'Widget', 'The content.'),
            ApiRow('placement', 'UiFloatingPanelPlacement', 'bottom, top, left or right of the Stack; the sides since 0.132.0.', def: 'bottom'),
            ApiRow('heading / title', 'String? / Widget?', 'A header with this title, which also names the panel; title takes the place of the words (0.132.0).'),
            ApiRow('onClose / collapsible', 'VoidCallback? / bool', 'A close button, and one that folds it to its header, with collapsed and onCollapsedChanged (0.132.0).', def: 'null / false'),
            ApiRow('actions / footer', 'List<Widget> / Widget?', 'Your own header buttons, and a footer under the scrolling content (0.132.0).'),
            ApiRow('resizable', 'bool', 'A handle on the edge that faces the content; size (with onSizeChanged and onResizeEnd) is its width at a side, its height at the top or bottom (0.132.0).', def: 'false'),
            ApiRow('minSize / maxSize', 'double', 'Limits of a resize; never more than the Stack has room for (0.132.0).', def: '200 / 640'),
            ApiRow('stretch / flush', 'bool', 'As long as the edge it is on; content edge to edge, for panel sections and lists that have their own padding (0.132.0).', def: 'false'),
            ApiRow('margin / insets', 'double? / EdgeInsets', "Px to the Stack's edges, and px kept free on top of that for a top bar or a rail (0.132.0).", def: '16 / zero'),
            ApiRow('scrollable', 'bool', 'The panel scrolls its content; false for content that scrolls itself, with a height (0.132.0).', def: 'true'),
            ApiRow('semanticLabel', 'String?', 'Names it for screen readers.'),
            ApiRow('maxWidth', 'double', 'Its widest.', def: '480'),
            ApiRow('glass', 'bool?', 'See-through surface, the same as UiBottomSheet.glass (0.41.2); solid under the high-contrast setting. Defaults to UiConfig.glass.'),
            ApiRow('glassStrength', 'UiGlassStrength', 'How see-through glass is (0.41.3), as on UiBottomSheet: clear for a map in the theme\'s brightness, frosted for anything else.', def: 'clear'),
            ApiRow('radius', 'bool?', 'Rounded corners. Defaults to UiConfig.radius.'),
            ApiRow('insetEnd', 'double', 'Px kept free at the inline end, beside the gutter (0.44.0); mirrored in RTL.', def: '0'),
          ],
        ),
        DocSection(
          name: 'Grid',
          widget: 'UiGrid',
          summary: 'Equal columns with a token gap: a fixed count (columns), or responsive with minColumnWidth, which fits as many columns of at least that width as there is room for (CSS auto-fit: a short last row of items widens to fill). Cells in a row share the row\'s height.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            UiGrid(minColumnWidth: _minCol, gap: 2, children: [for (var i = 1; i <= 6; i++) _Cell(i == 2 ? 'Cell $i\nis taller' : 'Cell $i')]),
            Wrap(spacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              for (final w in [80.0, 100.0, 140.0])
                UiButton(label: 'min ${w.round()}', size: UiSize.sm, variant: _minCol == w ? UiButtonVariant.primary : UiButtonVariant.outline, onPressed: () => setState(() => _minCol = w)),
            ]),
            UiGrid(columns: 4, gap: 1, children: [for (var i = 1; i <= 4; i++) _Cell('1/4')]),
          ]),
          code: 'UiGrid(minColumnWidth: 100, gap: 2, children: cells)\nUiGrid(columns: 4, gap: 1, children: cells)',
          api: const [
            ApiRow('columns', 'int', 'Fixed column count.', def: '12'),
            ApiRow('minColumnWidth', 'double?', 'Responsive: the narrowest a column may be. Overrides columns.'),
            ApiRow('gap', 'int', 'Spacing step: 0, 1, 2, 3, 4, 6, 8, 12, 20 (4 to 80 px).', def: '4'),
            ApiRow('collapseEmptyColumns', 'bool', 'auto-fit (true) or auto-fill (false) with minColumnWidth.', def: 'true'),
          ],
        ),
        DocSection(
          name: 'Stack & spacer',
          widget: 'UiStack · UiSpacer',
          summary: 'UiStack is a row or column with a token gap, cross-axis align and main-axis justify; wrap flows a row onto more lines. A stretched row is as tall as its tallest child. UiSpacer takes the free space in a row or column, pushing its neighbours apart.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            const UiStack(direction: Axis.horizontal, gap: 2, children: [_Cell('Logo'), UiSpacer(), _Cell('Sign in'), _Cell('Menu')]),
            const UiStack(direction: Axis.horizontal, wrap: true, gap: 2, children: [_Cell('Design'), _Cell('Build'), _Cell('Ship'), _Cell('Measure'), _Cell('Learn'), _Cell('Repeat')]),
            const UiStack(gap: 1, align: UiStackAlign.center, children: [_Cell('Centred'), _Cell('column')]),
          ]),
          code: 'UiStack(direction: Axis.horizontal, gap: 2, children: [\n  logo, const UiSpacer(), signIn, menu,\n])',
          api: const [
            ApiRow('direction', 'Axis', 'Row or column.', def: 'vertical'),
            ApiRow('gap', 'int', 'Spacing step.', def: '3'),
            ApiRow('align', 'UiStackAlign', 'start, center, end, stretch.', def: 'stretch'),
            ApiRow('justify', 'UiStackJustify', 'start, center, end, spaceBetween.', def: 'start'),
            ApiRow('wrap', 'bool', 'Flow onto more lines.', def: 'false'),
            ApiRow('UiSpacer.flex', 'int', 'Share of the free space.', def: '1'),
          ],
        ),
        DocSection(
          name: 'Container',
          widget: 'UiContainer',
          summary: 'Centres its child at a maximum width with 16px side padding: sm 640, md 860, lg 1100, xl 1320, full unlimited. On a phone it is simply the padded width.',
          demo: const UiContainer(size: UiContainerSize.sm, child: _Cell('Max 640 wide, centred')),
          code: 'UiContainer(size: UiContainerSize.md, child: page)',
          api: const [ApiRow('size', 'UiContainerSize', 'sm, md, lg, xl, full.', def: 'lg')],
        ),
        DocSection(
          name: 'Aspect ratio',
          widget: 'UiAspectRatio',
          summary: 'Holds its child at a width:height ratio. The child is stretched to fill and anything outside is clipped, so give images BoxFit.cover.',
          demo: UiAspectRatio(
            ratio: 16 / 9,
            borderRadius: BorderRadius.circular(t.radiusLg),
            child: DecoratedBox(decoration: BoxDecoration(gradient: t.gradientBrand.toGradient()), child: Center(child: UiText('16 : 9', variant: UiTextVariant.h3, color: t.primaryContrast))),
          ),
          code: 'UiAspectRatio(ratio: 16 / 9, child: Image(image: photo, fit: BoxFit.cover))',
          api: const [
            ApiRow('ratio', 'double', 'Width divided by height.', def: '16 / 9'),
            ApiRow('borderRadius', 'BorderRadius?', 'Clip to rounded corners.'),
          ],
        ),
        DocSection(
          name: 'Scroll area',
          widget: 'UiScrollArea',
          summary: 'A scroll box with a thin themed scrollbar and a max height. It scrolls on the chosen axis and clips the other; shorter content hugs.',
          demo: UiScrollArea(
            maxHeight: 140,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              for (var i = 1; i <= 12; i++) Padding(padding: EdgeInsets.symmetric(vertical: t.space1), child: UiText('Row $i')),
            ]),
          ),
          code: 'UiScrollArea(maxHeight: 140, axis: UiScrollAxis.y, child: list)',
          api: const [
            ApiRow('maxHeight', 'double', 'Height before it scrolls.', def: '240'),
            ApiRow('axis', 'UiScrollAxis', 'y, x or both.', def: 'y'),
            ApiRow('controller', 'ScrollController?', 'The main axis controller.'),
          ],
        ),
        DocSection(
          name: 'Splitter',
          widget: 'UiSplitter',
          summary: 'Two panes with a draggable divider, for tablets and wide layouts. The first pane stays between 10% and 90%. The divider\'s grab area is 20dp either side on touch; it is a slider for TalkBack and the keyboard (Left/Up shrink the first pane by 2%, Right/Down grow it). Give it a bounded height.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
            SizedBox(
              height: 160,
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radius)),
                child: UiSplitter(
                  ratio: _split,
                  onRatioChanged: (r) => setState(() => _split = r),
                  first: const Center(child: _Cell('Files')),
                  second: const Center(child: _Cell('Preview')),
                ),
              ),
            ),
            UiText('First pane: ${_split.round()}%', variant: UiTextVariant.caption),
          ]),
          code: 'UiSplitter(\n  ratio: split,\n  onRatioChanged: (r) => setState(() => split = r),\n  first: explorer,\n  second: viewer,\n)',
          api: const [
            ApiRow('first / second', 'Widget', 'The panes (start or top first).'),
            ApiRow('axis', 'Axis', 'horizontal: side by side; vertical: stacked.', def: 'horizontal'),
            ApiRow('ratio / onRatioChanged', 'double? / ValueChanged<double>?', 'The first pane\'s share, 10–90. Null keeps it inside.'),
            ApiRow('initialRatio', 'double', 'Starting share when uncontrolled.', def: '50'),
            ApiRow('label', 'String', 'The divider\'s accessible name.', def: "'Resize panes'"),
          ],
        ),
        DocSection(
          name: 'Resize handle',
          widget: 'UiResizeHandle',
          summary: 'A draggable edge that sets the size of the panel next to it. Put it on the panel\'s inner edge: a bottom panel\'s handle sits on its top, so dragging up grows it. Letting go near one of snaps settles on it; a double tap cycles the snaps. Keys: arrows by 16px (Shift 64), Home/End to min/max.',
          demo: DecoratedBox(
            decoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radius)),
            child: Column(children: [
              UiResizeHandle(size: _panel, min: 60, max: 240, snaps: const [80, 160], onChanged: (v) => setState(() => _panel = v)),
              SizedBox(height: _panel, child: Center(child: UiText('Panel: ${_panel.round()}px', variant: UiTextVariant.caption))),
            ]),
          ),
          code: 'UiResizeHandle(\n  size: height,\n  min: 60, max: 240, snaps: const [80, 160],\n  edge: UiResizeEdge.top,\n  onChanged: (v) => setState(() => height = v),\n)',
          api: const [
            ApiRow('size / onChanged', 'double / ValueChanged<double>', 'The panel size in px.'),
            ApiRow('min / max', 'double', 'Limits.', def: '0 / 10000'),
            ApiRow('snaps', 'List<double>', 'Sizes a release settles on.'),
            ApiRow('edge', 'UiResizeEdge', 'Where the handle sits on the panel.', def: 'top'),
            ApiRow('snapDistance', 'double', 'How near counts as a snap.', def: '28'),
            ApiRow('onResizeEnd', 'ValueChanged<double>?', 'After a drag, key or snap.'),
          ],
        ),
        DocSection(
          name: 'Panel section',
          widget: 'UiPanelSection',
          summary: 'A dense, collapsible titled group for inspector and settings panels. The heading is a button announced as expanded or collapsed; a collapsed body is not built. Header actions go in actions; collapsible false gives a fixed heading.',
          demo: Container(
            // Clip so a heading's hover fill and the section lines stay inside the rounded corners.
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: t.surface, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radius)),
            child: Column(children: [
              UiPanelSection(
                title: 'Sections',
                badge: '4',
                open: _sectionsOpen,
                onOpenChanged: (v) => setState(() => _sectionsOpen = v),
                actions: [UiIconButton(icon: const UiIcon(HugeIcons.strokeRoundedAdd01), label: 'Add section', size: UiSize.sm, onPressed: () {})],
                child: const UiText('Hero, About, Gallery, RSVP'),
              ),
              const UiPanelSection(title: 'Theme colours', titleCase: UiTitleCase.sentence, tip: 'The four colours every page of the design uses.', initiallyOpen: false, child: UiText('Primary, accent, surface')),
              const UiPanelSection(title: 'Layout', collapsible: false, divider: false, child: UiText('Always shown')),
            ]),
          ),
          code: "UiPanelSection(\n  title: 'Sections',\n  badge: '4',\n  actions: [addButton],\n  child: list,\n)",
          api: const [
            ApiRow('title', 'String', 'Heading, also the group\'s name.'),
            ApiRow('divider', 'bool', 'The line under the section; false on the last one in a bordered panel.', def: 'true'),
            ApiRow('tip', 'String?', 'One short explanation behind a ? in the header: hover, focus or tap (0.132.0).'),
            ApiRow('titleCase', 'UiTitleCase', 'The title in capitals, or as written: upper or sentence (0.132.0).', def: 'upper'),
            ApiRow('open / onOpenChanged', 'bool? / ValueChanged<bool>?', 'Controlled open state; null keeps it inside.'),
            ApiRow('initiallyOpen', 'bool', 'Uncontrolled start.', def: 'true'),
            ApiRow('collapsible', 'bool', 'False shows a fixed heading.', def: 'true'),
            ApiRow('badge', 'String?', 'Small count after the title.'),
            ApiRow('actions', 'List<Widget>', 'Header controls.'),
          ],
        ),
        DocSection(
          name: 'Sidebar layout',
          widget: 'UiSidebarLayout',
          summary: 'An app shell: a sidebar beside the page under a top bar when there is room; at or below breakpoint the sidebar becomes a drawer opened by a built-in menu button over a dimmed backdrop. The sidebar sits on the start side: on the right, sliding in from the right, in right-to-left text. Tapping the backdrop, Escape and the system back gesture close the drawer; focus moves into it on open and back to the opener on close; while open the page behind is hidden from screen readers, and screen readers get the backdrop as a Close navigation button. Widening past the breakpoint closes it. The slide is instant under reduced motion. For an app with its own top bar (a chat app), bar: false drops the built-in bar and menu button, fill: true gives the body all the space with no padding and no scroll view and keeps clear of the safe area, and UiSidebarLayout.of(context) tells the app whether it is in drawer mode (compact) and opens the drawer. sidebarHeader and sidebarFooter are fixed at the top and bottom of the sidebar, docked and in the drawer, with only the sidebar between them scrolling (a hairline shows under the header and over the footer while it is scrolled out of sight on that side); with fill the footer sits at the bottom of the screen. Its words (sidebarToggle, sidebarClose, sidebarLabel) come from UiStrings.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            UiSwitch(value: _shellRtl, onChanged: (v) => setState(() => _shellRtl = v), label: 'Right to left'),
            Directionality(
              textDirection: _shellRtl ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                height: 300,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: t.border)),
                    child: UiSidebarLayout(
                      open: _drawer,
                      onOpenChanged: (v) => setState(() => _drawer = v),
                      sidebarWidth: 200,
                      header: UiText(_nav, variant: UiTextVariant.h5),
                      sidebar: ListView(padding: EdgeInsets.all(t.space2), children: [
                        for (final n in ['Home', 'Projects', 'Settings'])
                          UiButton(
                            label: n,
                            block: true,
                            variant: n == _nav ? UiButtonVariant.secondary : UiButtonVariant.ghost,
                            onPressed: () => setState(() {
                              _nav = n;
                              _drawer = false;
                            }),
                          ),
                      ]),
                      body: UiText('The $_nav page. Below 860px wide (this demo) the sidebar is a drawer.'),
                    ),
                  ),
                ),
              ),
            ),
            const UiText('App shell: bar: false + fill: true, with the app\'s own top bar and a composer docked at the bottom, and a sidebar with a fixed New chat header and account footer around a long chat list.', variant: UiTextVariant.caption),
            Directionality(
              textDirection: _shellRtl ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                height: 340,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: t.border)),
                    // The demo sits mid-page: no safe-area insets here.
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      removeBottom: true,
                      removeLeft: true,
                      removeRight: true,
                      child: UiSidebarLayout(
                        bar: false,
                        fill: true,
                        breakpoint: 600,
                        sidebarWidth: 200,
                        open: _chatDrawer,
                        onOpenChanged: (v) => setState(() => _chatDrawer = v),
                        sidebarHeader: UiButton(label: 'New chat', block: true, icon: const UiIcon(HugeIcons.strokeRoundedAdd01), onPressed: () => setState(() => _chatDrawer = false)),
                        sidebarFooter: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          UiButton(label: 'My nurse visits', variant: UiButtonVariant.ghost, block: true, icon: const UiIcon(HugeIcons.strokeRoundedCalendar03), onPressed: () {}),
                          UiButton(label: 'Profile', variant: UiButtonVariant.ghost, block: true, icon: const UiIcon(HugeIcons.strokeRoundedUser), onPressed: () {}),
                        ]),
                        sidebar: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          for (final n in ['Dr Aminath', 'Dr Hassan', 'Clinic desk', for (var i = 1; i <= 20; i++) 'Conversation $i'])
                            UiButton(
                              label: n,
                              block: true,
                              variant: n == _chat ? UiButtonVariant.secondary : UiButtonVariant.ghost,
                              onPressed: () => setState(() {
                                _chat = n;
                                _chatDrawer = false;
                              }),
                            ),
                        ]),
                        body: Builder(builder: (context) {
                          final shell = UiSidebarLayout.of(context);
                          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Container(
                              padding: EdgeInsets.symmetric(horizontal: t.space3, vertical: t.space2),
                              decoration: BoxDecoration(border: Border(bottom: BorderSide(color: t.border))),
                              child: Row(spacing: t.space2, children: [
                                if (shell.compact) UiIconButton(icon: const UiIcon(HugeIcons.strokeRoundedMenu01), label: 'Chats', onPressed: shell.toggle),
                                Expanded(child: UiText(_chat, variant: UiTextVariant.h5)),
                              ]),
                            ),
                            Expanded(
                              child: ListView(padding: EdgeInsets.all(t.space3), children: [
                                for (var i = 1; i <= 12; i++) Padding(padding: EdgeInsets.only(bottom: t.space2), child: UiText('Message $i')),
                              ]),
                            ),
                            Container(
                              padding: EdgeInsets.all(t.space2),
                              decoration: BoxDecoration(border: Border(top: BorderSide(color: t.border))),
                              child: Row(spacing: t.space2, children: [
                                const Expanded(child: UiInput(placeholder: 'Write a message', semanticLabel: 'Message')),
                                UiIconButton(icon: const UiIcon(HugeIcons.strokeRoundedSent), label: 'Send', variant: UiButtonVariant.primary, onPressed: () {}),
                              ]),
                            ),
                          ]);
                        }),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ]),
          code: 'UiSidebarLayout(\n  bar: false,\n  fill: true,\n  sidebarHeader: UiButton(label: \'New chat\', block: true, onPressed: startNew),\n  sidebar: chats,                 // only this scrolls\n  sidebarFooter: accountAndVisits, // stays at the bottom\n  body: Builder(builder: (context) {\n    final shell = UiSidebarLayout.of(context);\n    return Column(children: [\n      MyTopBar(menu: shell.compact ? shell.toggle : null),\n      Expanded(child: messages),\n      composer,\n    ]);\n  }),\n)',
          api: const [
            ApiRow('sidebar / header / body', 'Widget', 'The navigation, the top-bar content and the page.'),
            ApiRow('sidebarHeader / sidebarFooter', 'Widget?', 'Fixed at the top / bottom of the sidebar, docked and in the drawer (the web [sidebar-header] / [sidebar-footer]); only sidebar scrolls between them; the safe area goes on these outer parts. (0.41)'),
            ApiRow('breakpoint', 'double', 'Widest layout that still uses the drawer.', def: '860'),
            ApiRow('sidebarWidth', 'double', 'Sidebar width (drawer: at most 84%).', def: '248'),
            ApiRow('open / onOpenChanged', 'bool? / ValueChanged<bool>?', 'Drive the drawer (close it on navigation).'),
            ApiRow('bar', 'bool', 'The built-in top bar and menu button. false: none; the app opens the drawer.', def: 'true'),
            ApiRow('fill', 'bool', 'App shell: the body gets all the space, no padding, no scroll view; the sidebar scrolls itself; both keep clear of the safe area.', def: 'false'),
            ApiRow('padding', 'EdgeInsetsGeometry?', 'Around the page: 24, or 16 in drawer mode; none with fill.'),
            ApiRow('scrollBody', 'bool', 'Wrap the body in a scroll view (ignored with fill).', def: 'true'),
            ApiRow('scrollSidebar', 'bool?', 'Wrap the sidebar in a scroll view; turn off for a ListView sidebar.', def: 'fill'),
          ],
          callbacks: const [
            ApiRow('UiSidebarLayout.of(context)', 'UiSidebarLayoutScope', 'Inside the layout: compact (drawer mode), open, toggle(), close(). maybeOf is null outside.'),
            ApiRow('toggle() / close() / compact', 'UiSidebarLayoutState', 'Through a GlobalKey.'),
          ],
        ),
        DocSection(
          name: 'Sidebar account',
          widget: 'UiSidebarAccount',
          summary: 'The signed-in person at the bottom of a sidebar, for sidebarFooter (0.86.0): avatar (the photo, or initials without one), name, a subtitle such as job title · section, an optional badge (Read-only) and a small hint line (Switch test account), with an unfold chevron saying it opens something. It is one button the full width of the footer: focusable, pressed with Enter or Space, with hover, pressed and focus-ring states, and disabled (or a null onPressed). Screen readers hear the name, subtitle and badge as its label and the hint as its hint. Long names and subtitles end in an ellipsis; in right-to-left text everything mirrors. onPressed opens your switcher or drawer (a UiDrawer, say); to open a UiMenu, build it as the menu\'s trigger, pass toggle as onPressed and the open state as expanded, which is announced and tints the button while the menu shows. collapsed shows only the avatar with the label as a tooltip, for a sidebar narrowed to an icon rail (UiSidebarLayout has no rail mode of its own, so the app sets it).',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            Wrap(spacing: t.space4, runSpacing: t.space2, children: [
              UiSwitch(value: _accountRail, onChanged: (v) => setState(() => _accountRail = v), label: 'Rail'),
              UiSwitch(value: _accountRtl, onChanged: (v) => setState(() => _accountRtl = v), label: 'Right to left'),
              UiSwitch(value: _accountReadOnly, onChanged: (v) => setState(() => _accountReadOnly = v), label: 'Read-only'),
            ]),
            Directionality(
              textDirection: _accountRtl ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                height: 300,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: t.border)),
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      removeBottom: true,
                      removeLeft: true,
                      removeRight: true,
                      child: UiSidebarLayout(
                        bar: false,
                        fill: true,
                        breakpoint: 0,
                        sidebarWidth: _accountRail ? 76 : 220,
                        sidebar: _accountRail
                            ? const SizedBox()
                            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                                for (final n in ['Dashboard', 'Cases', 'Settings']) UiButton(label: n, block: true, variant: UiButtonVariant.ghost, onPressed: () {}),
                              ]),
                        sidebarFooter: UiSidebarAccount(
                          name: _accountRtl ? 'އައިޝަތު މުހައްމަދު' : 'Aishath Mohamed Ibrahim Didi',
                          subtitle: _accountRtl ? 'ކްލާކް · ސެކްރެޓޭރިއެޓް' : 'Senior Clerk · Secretariat of the Addu City Council',
                          badge: _accountReadOnly ? (_accountRtl ? 'ކިޔުމަށް' : 'Read-only') : null,
                          badgeTone: UiStatus.warning,
                          hint: _accountRtl ? 'ޓެސްޓް އެކައުންޓް ބަދަލުކުރޭ' : 'Switch test account',
                          collapsed: _accountRail,
                          onPressed: () => setState(() => _accountPresses++),
                        ),
                        body: Padding(
                          padding: EdgeInsets.all(t.space4),
                          child: UiText('Pressed $_accountPresses time${_accountPresses == 1 ? '' : 's'}: an app opens its account switcher here.', variant: UiTextVariant.caption),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const UiText('As a menu trigger:', variant: UiTextVariant.caption),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: SizedBox(
                width: 260,
                child: UiMenu(
                  items: const [
                    UiMenuItem(label: 'Profile', value: 'profile'),
                    UiMenuItem(label: 'Switch account', value: 'switch'),
                    UiMenuItem(label: 'Sign out', value: 'sign-out', danger: true),
                  ],
                  onSelect: (item) => setState(() => _accountPicked = item.label),
                  builder: (context, toggle, open) => UiSidebarAccount(name: 'Ali Hassan', subtitle: 'Director · Planning', expanded: open, onPressed: toggle),
                ),
              ),
            ),
            UiText('Last chosen: ${_accountPicked.isEmpty ? 'nothing yet' : _accountPicked}', variant: UiTextVariant.caption),
          ]),
          code: 'UiSidebarLayout(\n  sidebar: nav,\n  sidebarFooter: UiSidebarAccount(\n    name: user.name,\n    subtitle: \'Clerk · Secretariat\',\n    badge: \'Read-only\',\n    badgeTone: UiStatus.warning,\n    hint: \'Switch test account\',\n    collapsed: rail,\n    onPressed: openSwitcher,\n  ),\n  body: page,\n)\n\n// Opening a menu:\nUiMenu(\n  items: accountItems,\n  onSelect: onAccount,\n  builder: (context, toggle, open) => UiSidebarAccount(name: name, subtitle: role, expanded: open, onPressed: toggle),\n)',
          api: const [
            ApiRow('name', 'String', 'The person\'s name; the avatar\'s initials when there is no image. Required.'),
            ApiRow('subtitle', 'String?', 'Second line, e.g. job title · section.'),
            ApiRow('image', 'ImageProvider?', 'Photo (the web src); initials without one or when it fails to load.'),
            ApiRow('badge / badgeTone', 'String? / UiStatus', 'A short label after the name (Read-only), part of the label.', def: 'neutral'),
            ApiRow('hint', 'String?', 'A small third line saying what it does (Switch test account); the semantic hint.'),
            ApiRow('showChevron', 'bool', 'The unfold chevron at the end.', def: 'true'),
            ApiRow('disabled', 'bool', 'Dimmed and not pressable (as is a null onPressed).', def: 'false'),
            ApiRow('collapsed', 'bool', 'Only the avatar, the label in a tooltip: for a sidebar narrowed to a rail.', def: 'false'),
            ApiRow('expanded', 'bool?', 'Whether the menu it opens is showing (the web gets aria-expanded from ui-menu): announced, and tinted while true.'),
            ApiRow('focusNode', 'FocusNode?', 'Its focus.'),
          ],
          callbacks: const [
            ApiRow('onPressed', 'VoidCallback?', 'Tap, click, Enter or Space. Null disables it. As a UiMenu trigger, pass the builder\'s toggle.'),
          ],
        ),
        DocSection(
          name: 'Swipe screens',
          widget: 'UiSwipeScreens · UiSwipeScreen',
          summary: 'Full-size screens side by side that a horizontal drag moves between (0.44.0): a chat with its map to the right. Screen i+1 sits at the inline end of screen i (to the left in right-to-left text). The screens follow the finger and snap on release: a quick flick moves one screen, otherwise past half the width moves and less springs back; under reduced motion the snap is instant. Only clearly horizontal drags are taken, so lists inside keep scrolling. On the first screen a drag that starts within leadingEdgeExclusion (24) of the leading edge is left to the app, so a drawer can open from there. An edgeSwipeOnly screen (a map that pans) gives every drag to its content, except one that starts in the 24px strip at its leading edge, which swipes back. Changing index animates there; a swipe calls onIndexChanged. Every screen keeps its state off screen, where it is not painted, focusable or read out; the new screen\'s label is announced. Apps add their own buttons or indicator (here, the segmented control).',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            Wrap(spacing: t.space3, runSpacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: [
              UiSegmented<int>(
                label: 'Screen',
                size: UiSize.sm,
                options: const [UiSegmentedOption(value: 0, label: 'Chat'), UiSegmentedOption(value: 1, label: 'Map')],
                value: _screen,
                onChanged: (v) => setState(() => _screen = v),
              ),
              UiSwitch(value: _screensRtl, onChanged: (v) => setState(() => _screensRtl = v), label: 'Right to left'),
            ]),
            Directionality(
              textDirection: _screensRtl ? TextDirection.rtl : TextDirection.ltr,
              child: SizedBox(
                height: 420,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radius),
                  child: DecoratedBox(
                    decoration: BoxDecoration(border: Border.all(color: t.border)),
                    child: UiSwipeScreens(
                      index: _screen,
                      onIndexChanged: (i) => setState(() => _screen = i),
                      screens: [
                        UiSwipeScreen(
                          label: 'Chat',
                          child: ColoredBox(
                            color: t.bg,
                            child: ListView(padding: EdgeInsets.all(t.space3), children: [
                              for (var i = 0; i < 14; i++)
                                Padding(
                                  padding: EdgeInsets.only(bottom: t.space2),
                                  child: UiChatBubble(mine: i.isOdd, child: Text(i.isOdd ? 'Any nurses near Henveiru?' : 'Three nurses are within 2 km. Swipe to the map to see them.')),
                                ),
                            ]),
                          ),
                        ),
                        UiSwipeScreen(
                          label: 'Map',
                          edgeSwipeOnly: true,
                          child: UiMap(
                            fill: true,
                            zoom: 14,
                            markers: const [
                              UiMapMarker(id: 'n1', lat: 4.1762, lng: 73.5105, label: 'Aminath Hassan, RN', tone: UiStatus.success),
                              UiMapMarker(id: 'n2', lat: 4.1738, lng: 73.5072, label: 'Ibrahim Rasheed, RN'),
                            ],
                            area: const UiMapArea(center: UiLatLng(4.1755, 73.5093), radiusMeters: 2000),
                            userAgentPackageName: 'com.zouriel.ui.showcase',
                            semanticLabel: 'Nurses near you',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ]),
          code: '''UiSwipeScreens(
  index: screen,
  onIndexChanged: (i) => setState(() => screen = i),
  screens: [
    UiSwipeScreen(label: 'Chat', child: chat),
    UiSwipeScreen(label: 'Map', edgeSwipeOnly: true, child: UiMap(fill: true, ...)),
  ],
)''',
          api: const [
            ApiRow('screens', 'List<UiSwipeScreen>', 'child, label (announced when shown), edgeSwipeOnly (only a leading-edge drag swipes back).'),
            ApiRow('index / onIndexChanged', 'int / ValueChanged<int>?', 'The shown screen; a new value animates there. A swipe calls onIndexChanged (the widget keeps the new screen even if you don\'t pass it back).', def: '0'),
            ApiRow('leadingEdgeExclusion', 'double', 'On the first screen, how far from the leading edge drags are left to the app (a drawer).', def: '24'),
            ApiRow('edgeWidth', 'double', 'The back-swipe strip of an edgeSwipeOnly screen.', def: '24'),
            ApiRow('uiSwipeScreensFlingVelocity', 'double', 'A release faster than this (px/s) moves one screen that way.', def: '400'),
          ],
        ),
        DocSection(
          name: 'Scroll story',
          widget: 'UiScrollStory',
          summary: 'Words that scroll past a visual that stays put (0.131.0), so one picture can change as the reader moves through what is said about it: a phone on a product page. From 60rem wide the two share the width; below that the visual pins to the top and the steps pass in the space under it. Nothing moves by itself. Scroll inside the panel.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
            UiSegmented<int>(
              label: 'Step',
              size: UiSize.sm,
              options: [for (final (i, n) in _storyNames.indexed) UiSegmentedOption(value: i, label: n)],
              value: _storyStep,
              onChanged: (v) => setState(() => _storyStep = v),
            ),
            SizedBox(
              height: 480,
              child: DecoratedBox(
                decoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radius)),
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: t.space4),
                  child: UiScrollStory(
                    breakpoint: 600,
                    step: _storyStep,
                    onStepChanged: (i) => setState(() => _storyStep = i),
                    lead: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      UiText('One order, start to finish', variant: UiTextVariant.h2),
                      UiText('The panel beside this stays while the words move.'),
                    ]),
                    visual: DecoratedBox(
                      decoration: BoxDecoration(color: t.surfaceRaised, border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radius)),
                      child: Center(child: UiText(_storyNames[_storyStep], variant: UiTextVariant.h3)),
                    ),
                    steps: const [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [UiText('Packed', variant: UiTextVariant.h3), UiText('The shop puts the order together.')]),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [UiText('On the boat', variant: UiTextVariant.h3), UiText('It leaves with the morning ferry.')]),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [UiText('Delivered', variant: UiTextVariant.h3), UiText('Someone signs for it at the door.')]),
                    ],
                  ),
                ),
              ),
            ),
          ]),
          code: '''UiScrollStory(
  lead: headline,
  visual: UiDeviceFrame(child: screen),
  steps: [packed, onTheBoat, delivered],
  onProgress: (at) => drive(at),
)''',
          api: const [
            ApiRow('lead / visual / steps', 'Widget / Widget / List<Widget>', 'The opening panel, what stays in view, and the panels of words after it.'),
            ApiRow('onProgress', 'ValueChanged<double>?', 'The position between panels: 0 on the lead, 1 on the first step, 1.5 halfway to the second.'),
            ApiRow('step / onStepChanged', 'int / ValueChanged<int>?', 'The panel being read; a new value scrolls there (at once under reduced motion).', def: '0'),
            ApiRow('visualAtStart', 'bool', 'The visual on the leading side when the two share the width.', def: 'false'),
            ApiRow('pinTop', 'double', 'Room for a bar over the top of the scroll view.', def: '0'),
            ApiRow('visualFraction', 'double', 'How much of the scroll view the pinned visual takes when narrow.', def: '.56'),
            ApiRow('breakpoint', 'double', 'The width from which the two sit side by side.', def: '960'),
          ],
        ),
        const ShelfSection(),
      ],
    );
  }
}

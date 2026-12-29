import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:zouriel_ui/zouriel_ui.dart';

import '../docs/doc.dart';
import 'artsies_sections.dart';
import 'messenger_sections.dart';
import 'media_page.dart' show DemoArt;
import 'navdata_sections.dart';

class DataPage extends StatefulWidget {
  const DataPage({super.key});

  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  /// A compact tinted tile for the 0.39 demo (colours, entrance, badge tone).
  Widget _tile(String title, String description, List<List<dynamic>> icon, {UiFeatureCardColors? colors, UiFeatureTone tone = UiFeatureTone.primary, UiFeatureTone? badgeTone, required int delay}) => UiFeatureCard(
        icon: UiIcon(icon),
        title: title,
        description: description,
        size: UiSize.sm,
        surface: UiFeatureSurface.tinted,
        controlRadius: true,
        trailingArrow: true,
        descriptionLines: 2,
        tone: tone,
        badgeTone: badgeTone,
        colors: colors,
        enter: true,
        enterDelay: Duration(milliseconds: delay),
        onPressed: () => setState(() => _ftOpened = title),
      );

  List<String> _tags = ['angular', 'flutter', 'design'];
  int _cardTaps = 0;
  UiFeatureTone _ftTone = UiFeatureTone.primary;
  UiChatBubbleSide _bubbleSide = UiChatBubbleSide.right;
  TextDirection _bubbleDir = TextDirection.rtl;
  bool _showTyping = false;
  bool _chatOpen = false;
  bool _chatBusy = false;
  bool _chatPictures = false;
  bool _chatSheet = false;
  UiChatLauncher _chatLauncher = UiChatLauncher.floating;
  UiChatLauncherSize _chatSize = UiChatLauncherSize.md;
  UiChatPosition _chatPosition = UiChatPosition.end;
  int _chatUnread = 1;
  String? _chatPreview;

  void _chatMessage(String text) => setState(() {
        _chatOpen = false;
        _chatUnread++;
        _chatPreview = text;
      });
  UiFeatureLayout _ftLayout = UiFeatureLayout.vertical;
  UiSize _ftSize = UiSize.md;
  int _ftTaps = 0;
  bool _ftRtl = false;
  String _ftOpened = '';
  int _ftRun = 0;
  int _glassWallpaperIndex = 0;
  static const _glassWallpapers = [
    'assets/demo/poster.jpg',
    'assets/demo/sunset.jpg',
    'assets/demo/slip.jpg',
  ];
  static final _mint = UiFeatureCardColors.tryParse(surface: '#E1F4EF', accent: '#4B8791');
  static final _blue = UiFeatureCardColors.tryParse(surface: '#E5F0FA', accent: '#4B8791');

  /// A boxed "window" for the live chat widget: it takes the box's size as the screen's.
  Widget _chatStage(BuildContext context) {
    final t = context.ui;
    const height = 520.0;
    const sheet = 140.0;
    return Container(
      key: const ValueKey('chat-widget-stage'),
      height: height,
      decoration: BoxDecoration(border: Border.all(color: t.border), borderRadius: BorderRadius.circular(t.radiusLg)),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, box) => MediaQuery(
          data: MediaQuery.of(context).copyWith(size: box.biggest, padding: EdgeInsets.zero, viewInsets: EdgeInsets.zero),
          child: Stack(children: [
            if (_chatSheet)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: sheet,
                child: ColoredBox(color: t.surfaceSubtle, child: const Center(child: Text('A sheet'))),
              ),
            UiChatWidget(
              open: _chatOpen,
              onOpenChanged: (v) => setState(() => _chatOpen = v),
              launcher: _chatLauncher,
              size: _chatSize,
              busy: _chatBusy,
              position: _chatPosition,
              unread: _chatUnread,
              preview: _chatPreview,
              previewId: _chatUnread,
              insets: _chatSheet ? const UiChatInsets(bottom: sheet + 16) : const UiChatInsets(),
              title: 'Demo assistant',
              launcherLabel: 'Open the demo assistant',
              closeLabel: 'Close the demo assistant',
              footer: UiChatComposer(onSend: (_) {}),
              panels: [
                if (_chatPictures)
                  UiChatPanel(
                    value: 'pictures',
                    label: 'Pictures',
                    badge: '2',
                    badgeLabel: '2 new',
                    busy: _chatBusy,
                    footer: const UiInput(placeholder: 'Describe a picture', semanticLabel: 'Describe a picture'),
                    child: UiList(children: [
                      for (final photo in const ['Harbour at dawn', 'Link road', 'Reef edge', 'Town square', 'Fish market', 'Old mosque', 'Palm garden', 'Night ferry'])
                        UiListItem(title: photo),
                    ]),
                  ),
              ],
              child: const UiChatBubble(child: Text('How can I help?')),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.ui;
    return DocPage(
      eyebrow: 'Components',
      title: 'Data display',
      lead: 'Badges, chips, avatars, cards, dividers, tables, lists, trees, timelines and more.',
      children: [
        DocSection(
          name: 'Badge',
          widget: 'UiBadge',
          summary: 'A small status or count label. Neutral is outlined; the other tones are solid. tier makes it the metal of a plan tier, gold, platinum or premium, the same in every theme. dot draws an 8px dot with no text; give it a semanticLabel. In right-to-left text or with a Thaana label (0.46.1) the pill grows to fit the marks below the line.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: [
            Wrap(spacing: t.space2, runSpacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: const [
              UiBadge(label: 'Neutral'),
              UiBadge(label: 'New', tone: UiStatus.primary),
              UiBadge(label: 'Active', tone: UiStatus.success),
              UiBadge(label: 'Pending', tone: UiStatus.warning),
              UiBadge(label: '3', tone: UiStatus.danger),
              UiBadge(dot: true, tone: UiStatus.success, semanticLabel: 'Online'),
              UiBadge.media(label: '0:24', leading: UiIcon(HugeIcons.strokeRoundedPlay)),
              UiBadge(label: 'Gold pass', tier: UiBadgeTier.gold),
              UiBadge(label: 'Platinum pass', tier: UiBadgeTier.platinum),
              UiBadge(label: 'Premium', tier: UiBadgeTier.premium),
              UiBadge(dot: true, tier: UiBadgeTier.gold, semanticLabel: 'Gold'),
              UiBadge(dot: true, tier: UiBadgeTier.platinum, semanticLabel: 'Platinum'),
              UiBadge(dot: true, tier: UiBadgeTier.premium, semanticLabel: 'Premium'),
            ]),
            // 0.46.1: Thaana's marks below the line stay inside the pill.
            Directionality(
              textDirection: TextDirection.rtl,
              child: Wrap(spacing: t.space2, runSpacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: const [
                UiBadge(label: 'މިހާރު ހުޅުވާލާފައި', tone: UiStatus.success),
                UiBadge(label: 'ދުވަސް ޓީއްގައި ކުރީ', tone: UiStatus.warning),
                UiBadge(label: 'ބުރާސްފަތި'),
                UiChip(label: 'ޑޮކްޓަރު', tone: UiStatus.primary),
                UiChip(label: 'ފާމަސީ ހުޅުވިފައި'),
              ]),
            ),
          ]),
          code: "UiBadge(label: 'Active', tone: UiStatus.success)\nUiBadge.media(label: '0:24', leading: UiIcon(HugeIcons.strokeRoundedPlay))\nUiBadge(dot: true, tone: UiStatus.success, semanticLabel: 'Online')\nUiBadge(label: 'Gold pass', tier: UiBadgeTier.gold)",
          api: const [
            ApiRow('label', 'String?', 'Text; required unless dot.'),
            ApiRow('tone', 'UiStatus', 'neutral, primary, success, warning, danger.', def: 'neutral'),
            ApiRow('onMedia', 'bool', 'Translucent dark scrim pill over photos/video (or use UiBadge.media).', def: 'false'),
            ApiRow('leading', 'Widget?', 'Optional icon before the label.', def: 'null'),
            ApiRow('tier', 'UiBadgeTier?', 'A plan tier: warm gold, cool platinum or violet premium, the same in every theme (AA in all of them; the edge keeps it visible on any page). UiTier is the same enum. Wins over tone.', def: 'null'),
            ApiRow('dot', 'bool', '8px dot, no text.', def: 'false'),
          ],
        ),
        DocSection(
          name: 'Chip',
          widget: 'UiChip',
          summary: 'A compact tag. With onRemove it shows a remove button named "Remove <label>" for screen readers; its touch target is padded to 48dp on phones.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space2, children: [
            Wrap(spacing: t.space2, runSpacing: t.space2, children: [
              for (final tag in _tags) UiChip(label: tag, onRemove: () => setState(() => _tags = [..._tags]..remove(tag))),
              if (_tags.isEmpty) UiButton(label: 'Reset tags', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _tags = ['angular', 'flutter', 'design'])),
            ]),
            Wrap(spacing: t.space2, runSpacing: t.space2, children: const [
              UiChip(label: 'Primary', tone: UiStatus.primary),
              UiChip(label: 'Success', tone: UiStatus.success),
              UiChip(label: 'Warning', tone: UiStatus.warning),
              UiChip(label: 'Danger', tone: UiStatus.danger),
              UiChip(label: 'With icon', leading: UiIcon(HugeIcons.strokeRoundedTag01)),
            ]),
          ]),
          code: "UiChip(label: 'flutter', onRemove: () => remove('flutter'))\nUiChip(label: 'Success', tone: UiStatus.success)",
          api: const [
            ApiRow('label', 'String', 'Text, also used to name the remove button.'),
            ApiRow('tone', 'UiStatus', 'Tinted fill and border.', def: 'neutral'),
            ApiRow('onRemove', 'VoidCallback?', 'Shows the remove button.'),
            ApiRow('leading', 'Widget?', 'Icon before the label.'),
          ],
        ),
        DocSection(
          name: 'Chat bubble',
          widget: 'UiChatBubble',
          summary: 'One message in a conversation. Your own (mine) sit at the inline end in the primary colour, the other side\'s at the inline start on the raised surface; in RTL they swap, unless mineSide is right (0.46.3), which keeps yours on the right in both directions. meta is a small line under the text (the time, read status). The corner nearest the speaker is tucked in. In a Column they align themselves, whatever its crossAxisAlignment: each takes the whole row, so text wraps at 80% of it, between words; inside an IntrinsicWidth short text stays on one line, and in a Row it wraps at 80% of the screen.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
            const UiChatBubble(meta: '09:40', child: Text("Hello, I'm on my way to you.")),
            const UiChatBubble(mine: true, meta: '09:41 · Read', child: Text('Thank you! The gate code is 2468.')),
            const UiChatBubble(meta: '09:43', child: Text('Arriving in about ten minutes. Is there parking nearby?')),
            SizedBox(height: t.space4),
            Wrap(spacing: t.space3, runSpacing: t.space2, children: [
              UiSegmented<UiChatBubbleSide>(
                label: 'Your messages',
                size: UiSize.sm,
                value: _bubbleSide,
                onChanged: (v) => setState(() => _bubbleSide = v),
                options: const [UiSegmentedOption(value: UiChatBubbleSide.end, label: 'Inline end'), UiSegmentedOption(value: UiChatBubbleSide.right, label: 'Right')],
              ),
              UiSegmented<TextDirection>(
                label: 'Direction',
                size: UiSize.sm,
                value: _bubbleDir,
                onChanged: (v) => setState(() => _bubbleDir = v),
                options: const [UiSegmentedOption(value: TextDirection.ltr, label: 'LTR'), UiSegmentedOption(value: TextDirection.rtl, label: 'RTL')],
              ),
            ]),
            Directionality(
              textDirection: _bubbleDir,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
                UiChatBubble(mineSide: _bubbleSide, meta: '09:40', child: const Text('އައްސަލާމު ޢަލައިކުމް، ދަނޑިވަޅެއް ބޭނުންތަ؟')),
                UiChatBubble(mine: true, mineSide: _bubbleSide, meta: '09:41', child: const Text('ޝުކުރިއްޔާ، މެންދުރު ފަހުން')),
                UiChatBubble(mine: true, mineSide: _bubbleSide, meta: '09:41', child: const Text('Is 3 pm okay?')),
                UiChatBubble(mineSide: _bubbleSide, meta: '09:42', child: const Text('Yes, see you at 3.')),
              ]),
            ),
          ]),
          code: "UiChatBubble(mine: true, meta: '09:41 · Read', child: Text('On my way'))\n\n// Yours on the right in LTR and RTL; the text keeps its own direction\nUiChatBubble(mine: true, mineSide: UiChatBubbleSide.right, child: Text('ޝުކުރިއްޔާ'))\n\n// or once for the app\nUiApp(config: UiConfig(chatMineSide: UiChatBubbleSide.right), home: ...)",
          api: const [
            ApiRow('child', 'Widget', 'The message, usually a Text.'),
            ApiRow('mine', 'bool', 'Your own message: inline end (or right, see mineSide), primary colour.', def: 'false'),
            ApiRow('mineSide', 'UiChatBubbleSide?', 'Where your own messages sit. end: the inline end, so the left in RTL. right: always the right, theirs always the left, in LTR and RTL; the tucked corners and meta line follow, laid out as in LTR, and a Text child takes its own direction (Thaana right to left, Latin left to right). Null follows UiConfig.chatMineSide.', def: 'UiConfig.chatMineSide (end)'),
            ApiRow('meta', 'String?', 'A small line under the text.'),
            ApiRow('semanticLabel', 'String?', 'Names the message ("You, 09:41").'),
          ],
        ),
        DocSection(
          name: 'Chat widget',
          widget: 'UiChatWidget · UiChatComposer · UiChatTyping · UiChatActions · UiChatSource',
          summary: 'Corner launcher (floating, hover pill, or draggable head) that opens a chat panel with header, optional notice line, auto-scrolling message log, quick-actions slot (UiChatActions), typing indicator (UiChatTyping), citation chips (UiChatSource), and multiline composer (UiChatComposer). Escape closes the panel while focus is in the chat. A log showing its newest message stays there when its height changes.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space2, children: [
            const UiChatBubble(child: Text('You can apply online before 1 December 2026.')),
            const Wrap(spacing: 6, children: [
              UiChatSource(label: 'HR-REQ-2026-0014', href: 'https://example.com'),
              UiChatSource(label: 'Application guide'),
            ]),
            UiChatActions(
              actions: const [
                UiChatAction(id: 'fill', label: 'Fill It In for Me'),
                UiChatAction(id: 'open', label: 'Open the Vacancy'),
              ],
              onPick: (_) {},
            ),
            Row(spacing: t.space2, children: [
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _showTyping = !_showTyping), child: Text(_showTyping ? 'Hide typing' : 'Show typing')),
              if (_showTyping) const UiChatTyping(),
            ]),
            UiChatComposer(attach: true, onSend: (_) {}),
            Wrap(spacing: t.space2, runSpacing: t.space2, children: [
              UiSegmented<UiChatLauncher>(
                value: _chatLauncher,
                onChanged: (v) => setState(() => _chatLauncher = v),
                options: [for (final v in UiChatLauncher.values) UiSegmentedOption(value: v, label: v.name)],
              ),
              UiSegmented<UiChatLauncherSize>(
                value: _chatSize,
                onChanged: (v) => setState(() => _chatSize = v),
                options: const [
                  UiSegmentedOption(value: UiChatLauncherSize.sm, label: 'Small bubble'),
                  UiSegmentedOption(value: UiChatLauncherSize.md, label: 'Medium bubble'),
                ],
              ),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _chatBusy = !_chatBusy), child: Text(_chatBusy ? 'Stop working' : 'Start working')),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _chatPictures = !_chatPictures), child: Text(_chatPictures ? 'Take the tab out' : 'Add a Pictures tab')),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _chatSheet = !_chatSheet), child: Text(_chatSheet ? 'Close the sheet' : 'Open a sheet below')),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _chatPosition = _chatPosition == UiChatPosition.end ? UiChatPosition.start : UiChatPosition.end), child: Text(_chatPosition == UiChatPosition.end ? 'Dock at the start' : 'Dock at the end')),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => _chatMessage('Your permit is ready to collect.'), child: const Text('A new message')),
              UiButton(size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => _chatMessage('Your building permit was approved this morning. Bring the original site plan and your ID card to the counter on Hithadhoo before Thursday to collect it, or ask for it to be delivered.'), child: const Text('A long message')),
            ]),
            _chatStage(context),
          ]),
          code: "UiChatWidget(\n  open: open,\n  onOpenChanged: (v) => setState(() => open = v),\n  title: 'Addu Assistant',\n  notice: 'Answers come from an AI and cite their source.',\n  closeOnBack: true,\n  insets: UiChatInsets(bottom: sheetHeight + 16),\n  size: UiChatLauncherSize.sm,\n  busy: thinking,\n  // The last message beside the closed bubble, then the badge\n  unread: unread,\n  preview: last?.text,\n  previewId: last?.id,\n  quickActions: UiChatActions(actions: actions, onPick: onPick),\n  footer: UiChatComposer(attach: true, onSend: onSend),\n  child: Column(children: messages),\n)\n\n// More tabs beside the chat (0.145.0)\nUiChatWidget(\n  tab: tab,\n  onTabChanged: (v) => setState(() => tab = v),\n  panels: [\n    UiChatPanel(\n      value: 'pictures',\n      label: 'Pictures',\n      badge: '2',\n      busy: drawing,\n      footer: search,\n      child: pictures,\n    ),\n  ],\n  child: Column(children: messages),\n)",
          api: const [
            ApiRow('open / onOpenChanged', 'bool / ValueChanged<bool>?', 'Two-way open state of the chat panel.', def: 'false'),
            ApiRow('panels', 'List<UiChatPanel>', 'More tabs beside the chat (0.145.0): value, label, badge, badgeLabel, busy, child and footer. A strip shows under the header once there is one. The child scrolls by itself and opens at its top; the footer stays below it, above the phone keyboard. busy turns a small ring beside the label. Tabs keep their scroll place, their state and what was typed.', def: '[]'),
            ApiRow('tab / onTabChanged', 'String? / ValueChanged<String>?', "The open tab: 'chat' or a panel's value. Null: the widget keeps it itself. Back to 'chat' when that panel is taken out. A pressed preview opens 'chat', the launcher the last tab.", def: 'null'),
            ApiRow('chatLabel', 'String', "The words on the chat's own tab.", def: 'Chat'),
            ApiRow('closeOnBack', 'bool', 'While the panel is open, the system back (button or gesture) closes it instead of leaving the page. The widget must be inside a route and have onOpenChanged.', def: 'false'),
            ApiRow('avatar', 'Widget?', 'Drawn in the header\'s 44px circle. Tapping the circle closes the panel, like the arrow; screen readers and keyboards use the arrow.'),
            ApiRow('child', 'Widget', 'The message log. A new message scrolls to the end if the newest was showing (within 48px); scrolled further up, the person stays put.'),
            ApiRow('launcher', 'UiChatLauncher', 'floating, hover, or draggable.', def: 'floating'),
            ApiRow('position', 'UiChatPosition', 'Logical corner (start or end; mirrors in RTL).', def: 'end'),
            ApiRow('unread', 'int', 'Unread count badge on the launcher. It waits while a message preview shows.', def: '0'),
            ApiRow('preview', 'String?', 'A new message: its text shows in a small bubble beside the closed launcher (on the side with room), then fades into the unread badge. Shows on each new non-empty text or new previewId; one that arrives while the chat is open is not shown later. Pressing it opens the chat; its close button and Escape dismiss it. Plain text, cut after three lines. Wins over the teaser; hidden while the bubble is dragged.'),
            ApiRow('previewId', 'Object?', 'The id of the message in preview. With it, the same words sent twice show twice (else set preview to null in between).'),
            ApiRow('previewDuration', 'Duration', 'How long the preview stays. Hovering or focusing it stops the clock; zero keeps it until it is closed.', def: '6 s'),
            ApiRow('previewCloseLabel', 'String', "Accessible name of the preview's close button.", def: "'Dismiss the message'"),
            ApiRow('onPreviewClosed', 'ValueChanged<UiChatPreviewCloseReason>?', 'The message preview went away: timeout, dismissed, or opened (the chat was). Not called when the app clears preview.'),
            ApiRow('title / subtitle / notice', 'String / String? / String?', 'Header title, subtitle, and optional notice strip.'),
            ApiRow('teaser / label / hint', 'String? / String / String', 'One-time teaser above floating launcher; two-line copy in hover pill.'),
            ApiRow('insets', 'UiChatInsets', 'top, bottom and side room kept between the window\'s edges and the chat. An edge left null keeps its usual gap (24 docked, 16 draggable; the open panel stops 16 from the top). The panel shrinks to fit; the draggable head moves clear and goes back when there is room.', def: 'UiChatInsets()'),
            ApiRow('size', 'UiChatLauncherSize', 'sm (52px bubble, 26px icon) or md (64px). The hover pill keeps its height and takes the smaller icon.', def: 'md'),
            ApiRow('busy / busyLabel', 'bool / String', 'While busy and closed, a ring turns around the launcher (still with reduced motion) and busyLabel is read after launcherLabel.', def: "false / 'Working'"),
          ],
        ),
        DocSection(
          name: 'Avatar',
          widget: 'UiAvatar · UiAvatarGroup',
          summary: 'An image with an initials fallback, also used when the image fails to load. Named by alt, else name. crop shows one box of the image, given as fractions (x, y, w, h, each 0 to 1), filling the circle, so a face from a photo needs no cropped file; cropPadding adds room around the box (0.25 of its size per side) and the box is kept inside the image. UiAvatarGroup overlaps them and shows "+N" past max.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space3, children: [
            Row(spacing: t.space2, children: const [
              UiAvatar(name: 'Aminath Shareef', size: UiSize.sm),
              UiAvatar(name: 'Ali Zahir'),
              UiAvatar(name: 'Mariyam', size: UiSize.lg),
              UiAvatar(name: 'Mariyam', size: UiSize.xl),
              UiAvatar(name: 'Square One', square: true),
              UiAvatar(image: NetworkImage('https://invalid.example/missing.png'), name: 'Broken Image'),
            ]),
            const UiAvatar(name: 'Aminath Hassan', dimension: 96),
            Wrap(spacing: t.space2, runSpacing: t.space2, crossAxisAlignment: WrapCrossAlignment.center, children: const [
              UiAvatar(image: AssetImage('assets/demo/sunset.jpg'), name: 'Whole photo', dimension: 64),
              UiAvatar(image: AssetImage('assets/demo/sunset.jpg'), name: 'Cropped to a box', dimension: 64, crop: UiAvatarCrop(x: 0.55, y: 0.2, w: 0.2, h: 0.3)),
              UiAvatar(image: AssetImage('assets/demo/sunset.jpg'), name: 'Cropped, no padding', dimension: 64, cropPadding: 0, crop: UiAvatarCrop(x: 0.55, y: 0.2, w: 0.2, h: 0.3)),
              UiAvatar(image: AssetImage('assets/demo/sunset.jpg'), name: 'Cropped', size: UiSize.sm, crop: UiAvatarCrop(x: 0.55, y: 0.2, w: 0.2, h: 0.3)),
              UiAvatar(image: AssetImage('assets/demo/sunset.jpg'), name: 'Cropped', size: UiSize.xl, crop: UiAvatarCrop(x: 0.55, y: 0.2, w: 0.2, h: 0.3)),
            ]),
            const UiAvatarGroup(max: 3, children: [
              UiAvatar(name: 'Aminath Shareef'),
              UiAvatar(name: 'Ali Zahir'),
              UiAvatar(name: 'Hawwa Nashidha'),
              UiAvatar(name: 'Ibrahim Moosa'),
              UiAvatar(name: 'Fathimath Ali'),
            ]),
          ]),
          code: "UiAvatar(image: NetworkImage(url), name: 'Ali Zahir')\nUiAvatar(image: NetworkImage(photoUrl), dimension: 96, crop: UiAvatarCrop(x: 0.42, y: 0.18, w: 0.12, h: 0.2))\nUiAvatarGroup(max: 3, children: [...])",
          api: const [
            ApiRow('image', 'ImageProvider?', 'Photo; initials show if it is missing or fails.'),
            ApiRow('name', 'String?', 'For initials and the accessible name.'),
            ApiRow('alt', 'String?', 'Accessible name override.'),
            ApiRow('size', 'UiSize', '26 / 30 / 38 / 56.', def: 'md'),
            ApiRow('dimension', 'double?', 'Any size in dp (a profile photo: 96, 128); overrides size, initials scale with it.'),
            ApiRow('crop', 'UiAvatarCrop?', 'A box of the image as fractions of its width and height (UiAvatarCrop(x:, y:, w:, h:), or UiAvatarCrop.fromRect of a Rect.fromLTWH) that fills the avatar, centred; a box that is not square in pixels is covered by its larger side. Null shows the whole image. The image is read first to keep it undistorted and nothing is drawn until it has loaded.', def: 'null'),
            ApiRow('cropPadding', 'double', 'Room added around the crop box on every side, as a fraction of its size, kept inside the image; 0 fits the box exactly.', def: '0.25'),
            ApiRow('position / repositionable', 'UiRepositionPosition / bool', 'Saved cover focal point and shared in-place editing state; use onPositionSave and onRepositionCancel.', def: 'center / false'),
            ApiRow('square', 'bool', 'Rounded square instead of a circle.', def: 'false'),
          ],
        ),
        DocSection(
          name: 'Card',
          widget: 'UiCard',
          summary: 'A surface with optional header and footer. With onTap the whole card is the target: it lifts on press and gets the focus ring. Glass cards support frosted, AA-preserving clear, and transparent liquid strengths. Put cards over a fixed wallpaper in UiGlassBackdrop to blur that wallpaper once and keep slices aligned while the cards move.',
          demo: Column(spacing: t.space3, children: [
            UiCard(
              header: const UiText('Monthly report', variant: UiTextVariant.h4, heading: true),
              footer: Row(mainAxisAlignment: MainAxisAlignment.end, spacing: t.space2, children: [
                UiButton(label: 'Share', variant: UiButtonVariant.ghost, size: UiSize.sm, onPressed: () {}),
                UiButton(label: 'Open', size: UiSize.sm, onPressed: () {}),
              ]),
              child: const UiText('Revenue grew 12% on last month, led by the new subscription plans.'),
            ),
            UiCard(
              onTap: () => setState(() => _cardTaps++),
              semanticLabel: 'Template card',
              child: Row(spacing: t.space3, children: [
                UiIcon(HugeIcons.strokeRoundedFile02, color: t.primary),
                Expanded(child: UiText('Tap this card ($_cardTaps)')),
                UiIcon(HugeIcons.strokeRoundedArrowRight01, color: t.textMuted, size: 18),
              ]),
            ),
            Row(spacing: t.space3, children: [
              Expanded(
                child: UiCard(
                  padding: UiSize.sm,
                  gap: 1,
                  align: UiStackAlign.center,
                  semanticLabel: 'Aisha Ibrahim, 24 photos',
                  onTap: () => setState(() => _cardTaps++),
                  children: const [
                    UiAvatar(name: 'Aisha Ibrahim', dimension: 64),
                    UiText('Aisha Ibrahim', variant: UiTextVariant.label, truncate: true),
                    UiText('24 photos', variant: UiTextVariant.caption),
                  ],
                ),
              ),
              Expanded(
                child: UiCard(
                  padding: UiSize.sm,
                  gap: 1,
                  align: UiStackAlign.center,
                  enabled: false,
                  semanticLabel: 'Ali Zahir, 8 photos',
                  onTap: () => setState(() => _cardTaps++),
                  children: const [
                    UiAvatar(name: 'Ali Zahir', dimension: 64),
                    UiText('Ali Zahir', variant: UiTextVariant.label, truncate: true),
                    UiText('8 photos', variant: UiTextVariant.caption),
                  ],
                ),
              ),
            ]),
            RepaintBoundary(
              key: const ValueKey('card-glass-demo'),
              child: SizedBox(
                height: 260,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(t.radiusLg),
                  child: UiGlassBackdrop(
                    image: AssetImage(_glassWallpapers[_glassWallpaperIndex]),
                    dim: 0.08,
                    transition: t.motionSlow,
                    child: Padding(
                      padding: EdgeInsets.all(t.space3),
                      child: Row(spacing: t.space3, children: [
                        for (final strength in UiCardGlassStrength.values)
                          Expanded(
                            child: UiCard(
                              glass: true,
                              glassStrength: strength,
                              padding: UiSize.sm,
                              children: [
                                UiText(strength.name, variant: UiTextVariant.h5),
                                const UiText('See the busy image through the static copy.', variant: UiTextVariant.caption),
                              ],
                            ),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
            UiButton(
              label: 'Cycle wallpaper',
              size: UiSize.sm,
              variant: UiButtonVariant.outline,
              onPressed: () => setState(() => _glassWallpaperIndex = (_glassWallpaperIndex + 1) % _glassWallpapers.length),
            ),
          ]),
          code: "UiCard(\n  padding: UiSize.sm,\n  gap: 1,\n  align: UiStackAlign.center,\n  semanticLabel: 'Aisha Ibrahim, 24 photos',\n  onTap: open,\n  children: [\n    UiAvatar(name: 'Aisha Ibrahim', dimension: 64),\n    UiText('Aisha Ibrahim', variant: UiTextVariant.label, truncate: true),\n    UiText('24 photos', variant: UiTextVariant.caption),\n  ],\n)",
          api: const [
            ApiRow('UiGlassBackdrop', 'Widget', 'Wrap a fixed image and these cards in UiGlassBackdrop to cache one downscaled blur. When image changes, the new image and blur are ready before the background and every card slice cross-fade together. Cards paint aligned slices while relayout and scrolling; liquid refraction is skipped in this mode. With image null, cards keep tint/rim/sheen without a blur layer.'),
            ApiRow('child / children', 'Widget? / List<Widget>?', 'Body widget, or vertical children laid out with gap and align.'),
            ApiRow('gap', 'int', 'Spacing step between children (0, 1, 2, 3, 4, 6, 8).', def: '0'),
            ApiRow('align', 'UiStackAlign', 'Cross-axis body alignment.', def: 'stretch'),
            ApiRow('header / footer', 'Widget?', 'Separated by a rule.'),
            ApiRow('padding', 'UiSize', '12 / 16 / 24.', def: 'md'),
            ApiRow('onTap', 'VoidCallback?', 'Makes the whole card a button.'),
            ApiRow('enabled', 'bool', 'false dims and disables taps on an interactive card.', def: 'true'),
            ApiRow('transition', 'Duration?', 'Cross-fade duration after the new image and blur are ready. Null follows t.motionSlow; zero is instant and reduced motion is always instant.', def: 'motionSlow'),
            ApiRow('glass', 'bool?', 'Frosted surface; defaults to UiConfig.glass.'),
            ApiRow('glassStrength', 'UiCardGlassStrength', 'frosted is the original surface, clear keeps the backdrop recognisable while squeezing it into the theme AA range, and liquid is at least 80% transparent with light blur, saturation, rim, sheen and optional edge refraction.', def: 'frosted'),
          ],
        ),
        DocSection(
          name: 'Feature card',
          widget: 'UiFeatureCard',
          summary: 'A product or service card for a landing page: an icon in a tinted badge, an optional eyebrow, a title, a description and an action with an arrow. With onPressed the whole card is one button, named "title, action label" and described by the description; the action is drawn inside it, not a second target. tone tints the badge and washes the surface (brand also draws the theme\'s brand gradient around the card and badge); layout is vertical or horizontal; size md or lg. enabled: false dims it. In a stretched row the actions line up at the bottom. The arrow flips in right-to-left text.',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space3, children: [
            Wrap(spacing: t.space3, runSpacing: t.space2, children: [
              UiSegmented<UiFeatureTone>(
                label: 'Tone',
                size: UiSize.sm,
                value: _ftTone,
                onChanged: (v) => setState(() => _ftTone = v),
                options: [for (final v in UiFeatureTone.values) UiSegmentedOption(value: v, label: v.name)],
              ),
              UiSegmented<UiFeatureLayout>(
                label: 'Layout',
                size: UiSize.sm,
                value: _ftLayout,
                onChanged: (v) => setState(() => _ftLayout = v),
                options: [for (final v in UiFeatureLayout.values) UiSegmentedOption(value: v, label: v.name)],
              ),
              UiSegmented<UiSize>(
                label: 'Size',
                size: UiSize.sm,
                value: _ftSize,
                onChanged: (v) => setState(() => _ftSize = v),
                options: const [
                  UiSegmentedOption(value: UiSize.sm, label: 'sm'),
                  UiSegmentedOption(value: UiSize.md, label: 'md'),
                  UiSegmentedOption(value: UiSize.lg, label: 'lg'),
                ],
              ),
            ]),
            UiFeatureCard(
              icon: const UiIcon(HugeIcons.strokeRoundedStethoscope),
              eyebrow: 'Find Doctor',
              title: 'Book a doctor today',
              description: 'See who is free at clinics near you and book in a minute.',
              actionLabel: 'Find a doctor',
              tone: _ftTone,
              layout: _ftLayout,
              size: _ftSize,
              onPressed: () => setState(() => _ftTaps++),
            ),
            UiText('Pressed $_ftTaps times', variant: UiTextVariant.caption),
            UiFeatureCard(
              icon: const UiIcon(HugeIcons.strokeRoundedAmbulance),
              title: 'Home nursing',
              description: 'Coming soon to your island.',
              actionLabel: 'Notify me',
              tone: _ftTone,
              layout: UiFeatureLayout.horizontal,
              enabled: false,
              onPressed: () {},
            ),
          ]),
          code: "UiFeatureCard(\n  icon: const UiIcon(HugeIcons.strokeRoundedStethoscope),\n  eyebrow: 'Find Doctor',\n  title: 'Book a doctor today',\n  description: 'See who is free near you.',\n  actionLabel: 'Find a doctor',\n  tone: UiFeatureTone.brand,\n  onPressed: openFinder,\n)",
          api: const [
            ApiRow('title', 'String', 'The heading (a header when the card is static).'),
            ApiRow('description / eyebrow', 'String?', 'The text under the title; a short tag above it, in capitals.'),
            ApiRow('icon', 'Widget?', 'Shown in the badge, sized 24 (lg 28) and coloured by the tone.'),
            ApiRow('actionLabel', 'String?', 'The action drawn at the bottom with an arrow.'),
            ApiRow('tone', 'UiFeatureTone', 'primary, accent (solid badge), brand (gradient border and ring), neutral.', def: 'primary'),
            ApiRow('layout', 'UiFeatureLayout', 'vertical, or horizontal with the badge at the start.', def: 'vertical'),
            ApiRow('size', 'UiSize', 'sm (16 padding, 40 badge, 20 icon, body-strong title, small description: the compact tile), md (24, 48) or lg (32, 56). xl counts as lg.', def: 'md'),
            ApiRow('surface', 'UiFeatureSurface', 'standard, or tinted: a soft wash in the tone (8%), no border, shadow only on hover; muted and primary words deepened to stay AA on the wash. Ignores glass. (Web: \'default\' | \'tinted\'.)', def: 'standard'),
            ApiRow('trailingArrow', 'bool', 'Without actionLabel, the whole card is one button named "title, description", with a small arrow that flips in RTL: at the end of the badge row when vertical, the end of the title row when horizontal or without an icon. Ignored with actionLabel.', def: 'false'),
            ApiRow('descriptionLines', 'int?', 'Clamp the description to this many lines with an ellipsis; null or 0 shows it all.'),
            ApiRow('controlRadius', 'bool', 'Use a text field\'s corner radius (t.radius) instead of the card\'s (t.radiusLg), so a tile matches the field above it. Still square when radius / UiConfig.radius is off. (Web: radius="control".)', def: 'false'),
            ApiRow('enabled', 'bool', 'false: dimmed and not tappable.', def: 'true'),
            ApiRow('glass / radius', 'bool?', 'Frosted surface, rounded corners; default from UiConfig.'),
            ApiRow('semanticLabel', 'String?', 'Replaces the spoken "title, action label" (or "title, description" for a trailingArrow card).'),
          ],
          callbacks: const [ApiRow('onPressed', 'VoidCallback?', 'Makes the whole card one button. Null: a static card.')],
        ),
        DocSection(
          name: 'Photo card',
          widget: 'UiPhotoCard',
          summary: 'A card that is a photo: the title, a line and a badge in white at the bottom, one target named by its own words. size wide is one big card across the page: 3:2, and 21:9 (at most 400 high) from 640 of its own width. It grows with its text, its scrim starts above the words so they read on any photo, and without a picture (or when it fails) it is a low band in the primary colour. sm to tall and layout stacked are the web card\'s other shapes.',
          demo: const PhotoCardDemo(),
          code: "UiPhotoCard(\n  size: UiPhotoCardSize.wide,\n  image: NetworkImage(album.cover),\n  position: album.focus,\n  title: 'Our wedding',\n  description: 'by Studio Reef · 312 photos',\n  badge: 'Not shown to guests',\n  onTap: () => open(album),\n)",
          api: const [
            ApiRow('title', 'String', 'The name of the card. Two lines at most when wide.'),
            ApiRow('description / kicker', 'String?', 'A line under the title; a small line at the top.'),
            ApiRow('image', 'ImageProvider?', 'The picture (the web\'s src). Decorative unless alt is given.'),
            ApiRow('position', 'UiRepositionPosition', 'The focal point the crop keeps, as UiReposition saves it.', def: 'centre'),
            ApiRow('size', 'UiPhotoCardSize', 'sm, md, lg, xl, tall (4:5) or wide.', def: 'md'),
            ApiRow('layout', 'UiPhotoCardLayout', 'overlay: words on the photo. stacked: the photo on top of a bordered card, the words under it.', def: 'overlay'),
            ApiRow('badge / badgeTone', 'String? / UiStatus', 'A short state beside the description.', def: 'null / neutral'),
            ApiRow('semanticLabel', 'String?', 'The accessible name, instead of the card\'s own words.'),
            ApiRow('pending / pendingLabel', 'bool / String', 'A shimmer in the card\'s shape, with nothing to press.', def: "false / 'Loading'"),
            ApiRow('linkLabel', 'String?', 'Stacked only: the words of the link line.'),
            ApiRow('link', 'bool', 'Announce the card as a link instead of a button.', def: 'false'),
          ],
          callbacks: const [ApiRow('onTap', 'VoidCallback?', 'What the card does. Null: only a picture.')],
        ),
        DocSection(
          name: 'Photo grid',
          widget: 'UiPhotoGrid',
          summary: 'Lays photo cards out as a named list. row and columns are a swipe row on phones, snapping card by card, and equal columns from 768: itemWidth is how wide each card is in the swipe row (72% unless you say, never wider than the page), gutter the side padding of the page, which the row is drawn into. A card reached with the keyboard comes fully into view. bento and mosaic are the web grid\'s two other shapes.',
          demo: const PhotoGridDemo(),
          code: "UiPhotoGrid(\n  variant: UiPhotoGridVariant.columns,\n  columns: 3,\n  itemWidth: const UiPhotoGridItemWidth.percent(44),\n  label: 'Beach weddings',\n  children: [\n    for (final d in designs)\n      UiPhotoCard(size: UiPhotoCardSize.tall, title: d.name, image: d.cover, onTap: () => open(d)),\n  ],\n)",
          api: const [
            ApiRow('children', 'List<Widget>', 'The cards; each is an item of the list.'),
            ApiRow('variant', 'UiPhotoGridVariant', 'row (3 columns from 768), columns, bento (a card\'s size sets its span) or mosaic (a tall feature, two tiles and a wide fourth).', def: 'row'),
            ApiRow('columns', 'int', 'columns: 2, 3 or 4 from 768.', def: '4'),
            ApiRow('itemWidth', 'UiPhotoGridItemWidth', 'A card\'s width in the swipe row: .percent(44) or .px(160). A value that makes no sense is the default. (Web: itemWidth="44%" or "160px".)', def: '.percent(72)'),
            ApiRow('gutter', 'double', 'The page\'s side padding (the web\'s --ui-page-gutter).', def: '20'),
            ApiRow('label', 'String?', 'The list\'s name for a screen reader.'),
          ],
        ),
        DocSection(
          name: 'Feature card: compact tinted',
          widget: 'UiFeatureCard',
          summary: 'The start-screen tile: two cards side by side under a text field, together exactly its width and equal in height (IntrinsicHeight + a stretched Row). size sm, surface tinted (a soft wash in the tone instead of a bordered card), controlRadius (the field\'s corners), trailingArrow (the whole card is one button named by its title and description, with an arrow that points the reading way) and descriptionLines: 2. They lift and cast a shadow on hover, scale a little on press, show the focus ring, and keep still when animations are off. On hover, focus or press the badge icon lifts a little and the arrow nudges towards the end. The second set gives the cards an app\'s own colours (colors: Dhirumi\'s nursing mint and prescription blue with a #4B8791 accent; switch to a dark theme to see the derived pair), a staggered entrance (enter, enterDelay), and badges in another tone than the card (badgeTone).',
          demo: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: t.space3, children: [
            UiSegmented<bool>(
              label: 'Direction',
              size: UiSize.sm,
              value: _ftRtl,
              onChanged: (v) => setState(() => _ftRtl = v),
              options: const [UiSegmentedOption(value: false, label: 'LTR'), UiSegmentedOption(value: true, label: 'RTL')],
            ),
            Directionality(
              textDirection: _ftRtl ? TextDirection.rtl : TextDirection.ltr,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
                  const UiInput(placeholder: 'Describe how you feel', semanticLabel: 'Ask'),
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
                      Expanded(
                        child: UiFeatureCard(
                          icon: const UiIcon(HugeIcons.strokeRoundedStethoscope),
                          title: 'Find a doctor',
                          description: _ftRtl ? 'Book a clinic visit near you' : 'Book a clinic visit near you.',
                          size: UiSize.sm,
                          surface: UiFeatureSurface.tinted,
                          controlRadius: true,
                          trailingArrow: true,
                          descriptionLines: 2,
                          onPressed: () => setState(() => _ftOpened = 'Find a doctor'),
                        ),
                      ),
                      Expanded(
                        child: UiFeatureCard(
                          icon: const UiIcon(HugeIcons.strokeRoundedAmbulance),
                          title: 'Nurse at home',
                          description: _ftRtl ? 'A nurse comes to you' : 'A nurse comes to you.',
                          tone: UiFeatureTone.accent,
                          size: UiSize.sm,
                          surface: UiFeatureSurface.tinted,
                          controlRadius: true,
                          trailingArrow: true,
                          descriptionLines: 2,
                          onPressed: () => setState(() => _ftOpened = 'Nurse at home'),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
            UiText(_ftOpened.isEmpty ? 'Tap a tile.' : 'Opened: $_ftOpened', variant: UiTextVariant.caption),
            UiButton(label: 'Replay the entrance', size: UiSize.sm, variant: UiButtonVariant.outline, onPressed: () => setState(() => _ftRun++)),
            Directionality(
              // A new key each replay: the cards are new, so their entrance plays again.
              key: ValueKey('ft-run-$_ftRun'),
              textDirection: _ftRtl ? TextDirection.rtl : TextDirection.ltr,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
                      Expanded(child: _tile('Nurse at home', 'A nurse comes to you.', HugeIcons.strokeRoundedAmbulance, colors: _mint, delay: 0)),
                      Expanded(child: _tile('Prescriptions', 'Order and refill your medicines.', HugeIcons.strokeRoundedMedicine01, colors: _blue, delay: 90)),
                    ]),
                  ),
                  IntrinsicHeight(
                    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [
                      Expanded(child: _tile('Book a clinic', 'An accent card with a primary badge.', HugeIcons.strokeRoundedStethoscope, tone: UiFeatureTone.accent, badgeTone: UiFeatureTone.primary, delay: 180)),
                      Expanded(child: _tile('Appointments', 'A primary card with an accent badge.', HugeIcons.strokeRoundedCalendar03, badgeTone: UiFeatureTone.accent, delay: 270)),
                    ]),
                  ),
                ]),
              ),
            ),
          ]),
          api: const [
            ApiRow('badgeTone', 'UiFeatureTone?', 'The badge\'s own tone (its tint and icon colour), e.g. an accent card with a primary badge. Icon 3:1 on its badge in every theme.', def: 'tone'),
            ApiRow('colors', 'UiFeatureCardColors?', 'The app\'s own surface and accent (UiFeatureCardColors(surface:, accent:, surfaceDark:, accentDark:), or .tryParse from hex/rgb strings). surface is the card\'s background (no border at rest); accent is the badge tint (14%), icon, arrow and hover/focus border; action words and eyebrow use the accent moved to 4.5:1. Title and description keep the theme\'s text colours. On a dark theme the missing dark colours are derived (the accent 18% into the theme surface; the accent lightened until 4.5:1). Wins over tone and badgeTone. Dark or light comes from the UiApp theme on the first frame, never the device brightness.'),
            ApiRow('enter / enterDelay', 'bool / Duration', 'A short entrance (fade and an 8px rise, motionSlow, decelerate) once, when the card first appears, after enterDelay (stagger cards with it). Off when animations are off.', def: 'false / zero'),
          ],
          code: "// Your own colours, a staggered entrance, a badge in another tone:\nUiFeatureCard(\n  colors: UiFeatureCardColors.tryParse(surface: '#E1F4EF', accent: '#4B8791'),\n  enter: true,\n  enterDelay: Duration(milliseconds: 90),\n  /* ... */\n)\nUiFeatureCard(tone: UiFeatureTone.accent, badgeTone: UiFeatureTone.primary, /* ... */)\n\nColumn(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [\n  const UiInput(placeholder: 'Describe how you feel', semanticLabel: 'Ask'),\n  IntrinsicHeight(\n    child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: t.space3, children: [\n      Expanded(\n        child: UiFeatureCard(\n          icon: const UiIcon(HugeIcons.strokeRoundedStethoscope),\n          title: 'Find a doctor',\n          description: 'Book a clinic visit near you.',\n          size: UiSize.sm,\n          surface: UiFeatureSurface.tinted,\n          controlRadius: true,\n          trailingArrow: true,\n          descriptionLines: 2,\n          onPressed: openDoctors,\n        ),\n      ),\n      Expanded(child: UiFeatureCard(/* ... */ tone: UiFeatureTone.accent, /* ... */)),\n    ]),\n  ),\n])",
        ),
        DocSection(
          name: 'Divider',
          widget: 'UiDivider',
          summary: 'A 1px rule, horizontal or vertical, optionally with a centred label.',
          demo: Column(children: [
            const UiDivider(),
            const UiDivider(label: 'or'),
            SizedBox(height: 32, child: Row(children: const [UiText('Left'), UiDivider(axis: Axis.vertical), UiText('Right')])),
          ]),
          code: "UiDivider()\nUiDivider(label: 'or')\nUiDivider(axis: Axis.vertical)",
        ),
        ...navdataDataSections(),
        const ContactChannelsSection(),
        const ContactChannelsSmsSection(),
        const TableCellSection(),
        const CoverCardsSection(),
        const CommentThreadSection(),
      ],
    );
  }
}

/// Portrait cards in the grid's swipe row at a chosen width, and one card alone.
class PhotoGridDemo extends StatefulWidget {
  const PhotoGridDemo({super.key});

  @override
  State<PhotoGridDemo> createState() => _PhotoGridDemoState();
}

class _PhotoGridDemoState extends State<PhotoGridDemo> {
  static const _art = [
    ('Sea glass', DemoArt(Color(0xFFBFE3E0), Color(0xFF1F5B66), width: 390, height: 844)),
    ('Lagoon at dusk', DemoArt(Color(0xFFF6C08A), Color(0xFF7C3B4C), width: 390, height: 844, sun: 0.6)),
    ('White sand', DemoArt(Color(0xFFF7EFE2), Color(0xFFB08A5B), width: 390, height: 844, sun: 0.5)),
  ];
  double _width = 44;

  Widget _row(String label, int cards) => UiPhotoGrid(
        variant: UiPhotoGridVariant.columns,
        columns: 3,
        itemWidth: UiPhotoGridItemWidth.percent(_width),
        label: label,
        gutter: context.ui.space4,
        children: [
          for (final (name, art) in _art.take(cards)) UiPhotoCard(size: UiPhotoCardSize.tall, title: name, image: art, onTap: () {}),
        ],
      );

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: [
        UiSegmented<double>(
          label: 'Card width on phones',
          size: UiSize.sm,
          value: _width,
          onChanged: (v) => setState(() => _width = v),
          options: const [UiSegmentedOption(value: 44, label: '44%'), UiSegmentedOption(value: 72, label: '72%')],
        ),
        _row('Beach weddings', 3),
        _row('Garden weddings', 1),
      ]);
}

/// The wide photo card over a scene, a white photo and a dark one, without a picture, and loading.
class PhotoCardDemo extends StatefulWidget {
  const PhotoCardDemo({super.key});

  static const scene = DemoArt(Color(0xFFF6C08A), Color(0xFF7C3B4C));
  static const white = DemoArt(Color(0xFFFFFFFF), Color(0xFFFFFFFF), sun: -1);
  static const dark = DemoArt(Color(0xFF05060A), Color(0xFF1B2233), sun: 0.8);

  @override
  State<PhotoCardDemo> createState() => _PhotoCardDemoState();
}

class _PhotoCardDemoState extends State<PhotoCardDemo> {
  /// Off at first: a shimmer that never stops would keep the whole page repainting.
  bool _pending = false;

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: context.ui.space4, children: [
        UiPhotoCard(size: UiPhotoCardSize.wide, image: PhotoCardDemo.scene, title: 'Our wedding', description: 'by Studio Reef · 312 photos', badge: 'Not shown to guests', onTap: () {}),
        UiPhotoCard(
          size: UiPhotoCardSize.wide,
          image: PhotoCardDemo.white,
          kicker: 'New',
          title: 'A white photo with a rather long name that runs onto a second line and then stops before it takes over the picture',
          description: 'by Studio Reef · 40 photos',
          onTap: () {},
        ),
        UiPhotoCard(size: UiPhotoCardSize.wide, image: PhotoCardDemo.dark, title: 'A dark photo', description: 'by Studio Reef · 8 photos', badge: 'New', badgeTone: UiStatus.primary, onTap: () {}),
        UiPhotoCard(size: UiPhotoCardSize.wide, title: 'No picture yet', description: 'by Studio Reef', badge: 'Not shown to guests', onTap: () {}),
        UiSwitch(value: _pending, onChanged: (v) => setState(() => _pending = v), label: 'Show the next one loading'),
        UiPhotoCard(size: UiPhotoCardSize.wide, image: PhotoCardDemo.scene, title: 'The party after', description: 'by Studio Reef · 96 photos', pending: _pending, pendingLabel: 'Loading the album', onTap: () {}),
      ]);
}

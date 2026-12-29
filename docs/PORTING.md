# Porting @zouriel/ui to Flutter

## HTVS viewer (0.147.0)

`UiHtvsViewer` is the web's `ui-htvs-viewer`, in its own library (`package:zouriel_ui/htvs.dart`) on `webview_flutter`.

- The web shows the page in a sandboxed frame, a phone in its own web view (Android and iOS only). A web view has no sandbox, so what
  is kept from the page differs: it gets no way into the app but `onMessage`, and may not leave its own address. Its site's cookies
  are the web view's, shared between viewers.
- The web's `links` opens a new tab. Here a tapped link is stopped and handed to `onLink`; the app opens it or not.
- `tell` / `reload` / `state` are on a `UiHtvsController` (the web's template reference). A message the page sends before it has
  finished loading isn't heard here.
- Full screen is a route with the same web view moved into it, so the reader keeps their place. The web uses the Fullscreen API, or
  covers the window where there is none.
- `src` must be a whole http(s) address; there is no "this site" for a relative one.
- `surface` is Flutter only: the web view to draw with, so widget tests need no platform view.

## Chat widget above the phone keyboard with a draggable launcher (0.146.1)

An Angular fault only: with `launcher="draggable"` the full-screen panel was fixed to the window, so the keyboard covered its footer.
Flutter already shortens the panel; it now has the test for the draggable launcher too.

## Image picker: chosen and being made (0.146.0)

`UiImagePicker` takes `selectedId` (Angular had it, Flutter lacked it) and `UiImagePickerItem.pending`: a spinner where the picture will
appear, not pickable, the others still are. The icon colour fix of 0.146.0 is Angular only: there the theme's icon colour beat the text colour
on filled surfaces; Flutter icons already take their colour from the surface they are on.

## Tabs in the chat widget (0.145.0)

- `UiChatWidget.panels` takes `UiChatPanel`s (web: projected `ui-chat-panel`s), with `tab` / `onTabChanged` (web
  `[(tab)]`) and `chatLabel`. `child` and `footer` are the web's default and `[panel-footer]` slots. `tab` null: the
  widget keeps the open tab itself; the web's model does that by nature.
- Hidden tabs stay laid out in both, so the chat goes on following its newest message behind another tab. A panel is
  built (web: displayed) when it is first opened.
- The app switching tabs moves the focus to where it last was in the new tab. Never there, it goes to the chat panel
  itself (web: to the tab's scrolling body). A tap on the strip closes the phone's keyboard.
- Full screen on a phone, the chat ends above the keyboard. The web follows the visual viewport; Flutter reads
  `viewInsets`, less what the page has already made room for.
- `UiTab.busy` / `busyLabel` are the web's. The web's `ui-tab [controls]` is an `aria-controls` id with no meaning here.

## In-place photo repositioning

- `UiReposition` mirrors Angular `ui-reposition`: an `ImageProvider`, `UiRepositionPosition` focal point, active flag, circle option, and save/cancel callbacks. It inserts an `OverlayEntry` only for painting above the page; it never pushes a route. The overlay cuts the frame out of the theme overlay colour, paints the cover-scale photo faintly outside and fully inside, and keeps controls above or below the frame inside the viewport.
- Dragging uses raw pointer events so touch never scrolls an enclosing view while active. Cover geometry clamps both axes and locks any axis without overflow; arrows move one percentage point (ten with Shift), Enter saves, and Escape restores/cancels. `UiCoverHero` and `UiAvatar` forward the same position/edit callbacks.

## File upload camera capture

- **`UiFileUpload.cameraPicker` / `cameraLabel`** (web: `cameraAction` / `cameraLabel`) adds a primary full-width camera button above the dropzone. It asks the plugin-agnostic picker for one `image/*` file and sends it through `onFilesSelected`; `enabled: false` disables both camera and ordinary picker. The web also exposes `capture` for the ordinary native file input.

## Filter inline count

- **`UiFilterCountStyle.inline`** (web: `countStyle="inline"`) formats the active button label with `UiStrings.filterCountInline` (`{label} ({n})`) instead of drawing the corner badge. Its semantics stay `"Filter, {n} on"` through `filterOn`; zero shows the plain label. `UiFilter` forwards the style to `UiFilterButton`, and `badge` remains the default.

## Responsive sheet-or-modal, footerLeading & showUiBottomSheet

- **`UiModal.footerLeading` / `UiBottomSheet.footerLeading`** (web: `[modal-footer-start]` / `[sheet-footer-start]`): optional inline-start widget in the footer bar (e.g., a `3 / 6` counter), mirrored automatically in RTL via `AlignmentDirectional`. Without `footerLeading`, both keep their existing end-aligned / full-width footer layout.
- **`showUiBottomSheet<T>`**: route helper pushing a `UiBottomSheet` on `UiDialogRoute` with `uiSheetTransition(..., UiDrawerSide.bottom)`, handling multi-snap state, close-button / drag-to-0 / backdrop / Escape / Back dismissal (`closeOnBackdrop` and `closeOnEscape`). `UiFilter` now reuses `showUiBottomSheet`.
- **`showUiModal(..., sheetBelow:, sheetSnaps:)`** (web: `ui-modal [sheetBelow] [sheetSnaps]`): below `sheetBelow` logical px, opens `showUiBottomSheet` with the same body, `footerLeadingBuilder`, and `footerBuilder`; at or above `sheetBelow` (or when `sheetBelow` is null), opens a centred `UiModal`.
## Selectable corner overlays, order badge & SelectionBar Done / docked mode

- `UiSelectable` gains logical corner overlay slots `topEnd`, `bottomStart`, `bottomEnd` (positioned
  with `PositionedDirectional` at `space1` inset inside `IgnorePointer`), `order` (optional 1-based
  selection index rendered as a primary `UiBadge` in `topEnd`), `dimmed` (`0.45` opacity), and a
  default `surfaceRaised` tile background.
- `UiSelectionBar` gains `cancelLabel` (renders a ghost `UiButton` such as `"Done"` instead of the
  `Cancel01` icon button, and includes its width in `UiSelectionBar.labelledWidth`), `docked`
  (`surface` background, `1px` top border, `space2`/`space3` padding plus bottom safe-area inset),
  and `maxWidth` (constrains and centres the inner bar row).

## Tabs alignment, glow appearance and strip-only mode

- `UiTabsAlignment.center` is the web `align="center"`: fitting tabs sit in the middle of the
  full-width bottom rule, while an overflowing strip begins at tab 0 and scrolls horizontally.
- `UiTabsAlignment.fill` is the web `align="fill"`: every tab gets an equal `Expanded` share of the
  strip, centres its content, and truncates long labels with `TextOverflow.ellipsis`.
- `UiTabsAppearance.glow` is the web `appearance="glow"`: omits the 1px strip hairline and 2px
  selected underline, rendering a single radial-gradient accent glow (`_GlowPainter`) in an
  `AnimatedPositioned` under the selected tab that moves on selection (instant when `uiAnimate` is
  false).
- `UiTab.child` is optional. When every tab omits it, `UiTabs` renders only the strip, with no panel
  semantics or `space4` panel gap. If any tab has a child, all panel states stay mounted as before.
## Cover hero, on-media scope, editable text and context-menu tap

- `UiOnMediaScope` is the inherited twin of the web `[data-on-media]` context. `UiCoverHero` enables
  it only while a cover image is present; `UiText` standard tone, ghost/link `UiButton`, ghost/link
  `UiIconButton`, and `UiEditableText` then use `mediaOnScrim`, soft scrim shadows and translucent
  hover feedback. Explicit `UiText.color`, `UiEditableText.style.color`, and non-media tones still win.
- `UiEditableText.variant` uses the `UiTextVariant` scale, `block` fills its row, and `onMedia`
  enables the same view treatment outside a scope. Its edit field remains an opaque surface. The old
  unconditional `color: t.text` is gone, so an explicit `style.color` survives in both view and edit.
- `UiContextMenu.openOnTap` adds a primary-tap gesture and semantics action without changing the
  existing default (right-click, touch/stylus long-press, Menu key and Shift+F10).
- `UiCoverHero`: `ImageProvider? image`, responsive default height (272; 320 from 900 wide), optional
  bottom/top/start fades, editable cover menu, and `topStart` / `topEnd` / `child` / `actions` slots.
  The start gradient is directional; missing and failed images use the page background and ordinary
  ink. Flutter paints the same four-stop bottom-to-page fade and light top/start scrims as the web.

## Card body layout & interactive semantics

- Web `ui-card [pressable]` (the card itself is the button: role=button, focus, Enter/Space, `activate`) maps to
  `UiCard(onTap: ...)`. Web `[interactive]` stays a visual hover lift only, for a card wrapped in a link or
  button; Flutter has no separate flag because a card without `onTap` is never a button.

- `UiCard` accepts `children` (mutually exclusive with `child`), `gap` (spacing step via `uiSpace`),
  `align` (`UiStackAlign`, matching web `align` including centered text alignment), and `enabled`
  (dims to 0.5 and suppresses hover lift/taps when `false`). Angular gained the matching `gap`,
  `align`, `activate`, `ariaLabel`, `disabled`, and keyboard Enter/Space activation on `interactive`
  cards.

## Static glass backdrop (0.109.0, cross-fade update)

- `UiGlassBackdrop(image:, dim:, color:, child:)` is the Flutter twin of `ui-glass-backdrop`. It
  paints the cover-fit background and a single quarter-resolution cached blur. Glass `UiCard`s below
  it paint a source slice mapped from the backdrop's render coordinates; they retain their tint,
  rim and sheen and do not create a `BackdropFilter`.
- A scroll notification repaints the slices so repaint boundaries that move at composite time stay
  aligned. Relayout and size animation use the same render-coordinate mapping. The cached image is
  disposed when the image changes or the backdrop is disposed; a quiet backdrop has no ticker or
  frame source after the cache is ready.
- `transition` is an optional `Duration`; null follows `context.ui.motionSlow`, zero swaps instantly,
  and `context.uiAnimate == false` also swaps instantly. A new image is decoded and blurred before
  it is added as a second source/blur pair. The full backdrop and every card slice use the same
  opacity progress. An update during a fade starts the next fade from the currently visible blend
  and drops any older pending target; after the fade the old `ui.Image`s are disposed. The one
  `AnimationController` exists only for that fade and stops at completion.
- `UiCardGlassStrength.liquid` keeps its static saturation matrix but skips liquid refraction in this
  mode. With `image: null`, nested cards have no blur layer. Cards outside the scope keep their live
  glass filters.

## Text tones/truncate, media badge & list title/hint

- `UiText`: `truncate` (shorthand for `maxLines: 1, overflow: TextOverflow.ellipsis`) and `tone`
  (`UiTextTone`: `standard`, `muted`, `onMedia`, mapping web `'default' | 'muted' | 'on-media'`).
  `onMedia` paints `mediaOnScrim` (90% alpha for `caption`/`h6`) with a 1px dark scrim shadow; an
  explicit `color` still wins.
- `UiBadge`: `leading` (icon before `label` with `space1` gap, tinted to the badge ink at 12px) and
  `onMedia` / `UiBadge.media(...)` (translucent 62% `mediaScrim` fill + `mediaOnScrim` ink, matching
  `UiLikeCount`). Kept out of `UiStatus` (and separate from `UiBadgeTone` in `button.dart`) so
  existing `UiStatus` switches stay intact.
- `UiListItem`: optional `title` (medium weight) and `hint` (muted single-line ellipsized) with a
  2px vertical gap; `child` is optional when `title` is given.
## UiFab inverted tone and UiSpeedDial

- **`UiFabTone.inverted`** (web: `tone="inverted"`): uses `t.text` (`--ui-color-text`) as the fill,
  `t.bg` (`--ui-color-bg`) as the contrast ink, `Color.lerp(t.text, t.bg, 0.12)` on hover, a 1 px
  outer ring (`UiRingShadow(color: Color.lerp(t.text, t.bg, 0.35)!, spread: 1)` /
  `0 0 0 1px color-mix(...)`), and `t.shadow2` — guaranteed >= 7:1 contrast in every light and dark
  theme with no per-theme overrides. `UiFab` also wraps its child in `DefaultTextStyle.merge` so a
  nested `UiShutterLoader` inherits `ink` (matching web `currentColor`), and accepts optional
  `expanded` (`Semantics(expanded:)`). Web-only `position="static"` lays `ui-fab` out inline inside
  containers such as `ui-speed-dial` (Flutter's `UiFab` is already inline by design).
- **`UiSpeedDial`** (web: `ui-speed-dial`, in `@zouriel/ui/button` and `src/button/speed_dial.dart`):
  sits inside `UiFabHost` (or any layout) and renders its open action stack above the trigger via
  `OverlayPortal.overlayChildLayoutBuilder` with an outside barrier excluding the trigger rect (so
  outside taps dismiss without activating underlying buttons, while tapping the trigger toggles it).
  Actions stack bottom-up above the trigger (`actions[0]` closest), horizontally centred over the
  trigger with pill labels (`surfaceRaised`, `border`, `shadow2`) on the inline-start side (flipping
  only when pinned to the start edge). Default `+` rotates 45° (`0.125` turns); a projected
  `UiShutterLoader` is automatically held still at rest (`UI_SHUTTER_STILL` on web, `UiShutterScope`
  in Flutter), skips rotation, and plays one burst on open and on close. Staggered entrance/exit
  uses `45 ms` open / `30 ms` close steps and jumps immediately under reduced motion (`uiAnimate`
  false / `prefers-reduced-motion` / `.ui-no-anim`). Escape closes and restores focus to the trigger.

## Plan card add-on (0.76.0)

`UiPlanCard.addOn` / `addOnNote` / `addOnValue` / `onAddOnChanged` (web: `addOn`, `addOnNote`,
`[(addOnChecked)]`, `addOnDisabled`): an optional tick row between the features and the action, for an
extra like "Add the AI designer" (+MVR 77 a month). The web's two-way `model` becomes value +
callback, and `addOnDisabled` becomes a null `onAddOnChanged`, as for every Flutter control. The whole
row is one `UiInteractive` (checked semantics, label "label, note", child semantics excluded) painting
a `UiCheckMark`; the web row is a `<label>` round a native checkbox whose `aria-label` is the same
"label, note" and whose visible text is `aria-hidden`, so both read one checkbox. Look: `radius`
corners, `surfaceSubtle` fill (hover `surfaceHover`), `border`, which turns to the tier's border
(primary without a tier) when ticked; focus ring on the row. The card never changes its price: the
caller shows the total, on its button for example.

## Tour anchors on bottom-nav items and tabs (0.75.1)

`UiBottomNavItem.anchor` and `UiTab.anchor` (web: `UiBottomNavItem.anchor`, `ui-tab [anchor]`) let a
tour step point at one destination or one tab, which apps can't wrap because the library builds those
buttons. When set, the item's tile (inside its `Expanded`, so the anchor box is the whole tile) or the
tab's `_TabButton` is wrapped in `UiTourAnchor`; null or empty adds nothing. The web puts
`[uiTourAnchor]` on the `<button>`, whose id now accepts null/empty and then registers nothing; the
directive and its registry (`UiTourAnchors`) moved to the core entry point (still re-exported from
`@zouriel/ui/guidance`), because importing guidance from navigation pulled the whole tour into every
app's first paint (+125 kB). Flutter has no such cost: Dart tree-shakes per class.

## Guidance: tour, offer card, checklist, starters, UiGuidance (0.75.0)

- **UiGuidance** is line-for-line the web class (same refusal order, same day key, claim before the
  first await). It is a `ChangeNotifier` (listen for `active`); `UiGuidanceScope` replaces
  `provideUiGuidance` / `UI_GUIDANCE`. The store's optional day count is two methods with defaults
  (`readDayCount` returns null = kept in memory) instead of optional members.
- **Tour**: `UiTour.start(context, spec)` inserts an entry in the root `Overlay`. Anchors are found
  through a registry of `UiTourAnchor` states; an anchor must be built and laid out, so an unbuilt
  row of a lazy list (`ListView.builder` far below) counts as missing and its step is left out (the
  web finds any element in the DOM). The scrim is a painted even-odd path; the bubble is placed by
  a `SingleChildLayoutDelegate` that ports the web `layout()` (same sides, gap 12, margin 12, plus
  the safe area). The anchor is followed by a post-frame callback rather than a ticker, so an open
  tour asks for no frames while nothing moves (the breathing ring does, unless animations are off).
  Focus stays in a `FocusScope`; Escape goes through `HardwareKeyboard`; `BlockSemantics` hides the
  page; the step is announced with `SemanticsService.sendAnnouncement`. The first step's cut-out
  appears in place (the web's grows from its first box); later steps glide unless calm.
- **Touch targets**: the web's coarse-pointer `::before` areas become `UiInteractive` touch padding,
  so on phones the tour's head row and the offer card's link take more height; the 28px × buttons
  are positioned so their drawn box stays where the web draws it.
- **Starters**: `UiStarterGrid` ports `repeat(auto-fit, minmax(min(100%, 200px), 1fr))` (columns =
  how many 200px tracks fit, at most the number of cards; rows as tall as their tallest card).
- **Not ported**: `ui-starter-card`'s `href` (apps navigate in `onTap`). `UiOfferVariant.standard`
  is the web's `'default'` (a reserved word in Dart).

## Shift-click straight lines (0.68.0)

`UiPathEditor` (draw mode) and `UiImageEditor` (erase/restore) remember where the last stroke ended;
a press with Shift held strokes straight from there to the press with the current brush, as one
stroke (path editor: one `onStroke`, samples about half a nib apart along the segment; image editor:
`UiImageEdit.lineTo`, one undo step). Shift + drag goes straight to the press and then carries on
freehand in the same stroke (neither editor did anything with Shift in a draw stroke before).

- **Shift**: the web reads `shiftKey` on the pointer events plus keydown/keyup on the focused host;
  Flutter reads `HardwareKeyboard.instance.isShiftPressed` at the press and follows Shift for the
  preview with a `HardwareKeyboard` handler, so it works whatever has focus.
- **Touch**: Angular `straightLine` input on both components; Flutter `UiPathEditor.straightLine`
  and `UiImageEditorController.straightLine` (the image editor's settings live on its controller).
- **Forgetting the point**: image editor on undo, redo, reset, a new picture and any mode change.
  The path editor's host owns undo, so it forgets on a mode or brush-kind change and on any `items`
  change that isn't the host keeping the stroke just reported; `clearLineStart()` (on
  `UiPathEditorState` in Flutter) does it by hand.
- **Preview**: a dashed line from the point to a hovering mouse or pen. Tests read it through the
  `@visibleForTesting` `UiPathEditorState.linePreview` (editor units) and
  `UiImageEditorController.linePreview` (local pixels); Angular renders `.line-preview`.

## UiImageEditor (0.67.0)

`ui-image-editor` / `UiImageEditor` crop a picture and erase or restore parts of it. The pixel work
is shared code in spirit: `image-edit.ts` and `image_edit.dart` are line-for-line twins (same mask,
same brush falloff, same crop maths and JavaScript-style rounding), and `image_edit_test.dart` checks
the same numbers as `image-edit.spec.ts`.

- **Model**: original straight-RGBA pixels + a one-byte mask (255 keep, 0 erased) + a crop. Brushes
  only change the mask, so restore always brings back the original. A stroke paints capsules
  (distance to each piece of a smoothed curve through the pointer positions), not stamped dabs, so
  soft edges have no scallops.
- **Undo**: per-stroke diffs of the 64 x 64 mask tiles a stroke touched, before and after,
  run-length encoded; crop steps keep the two rectangles; 100 steps within 64 MB.
- **Two fingers**: the first finger's stroke starts at once; a second finger cancels it (the saved
  tiles are written back) and the gesture becomes pan + pinch, so nothing is painted.
- **API shape**: Angular `model()`s (`mode`, `brushSize`, `brushSoftness`, `crop`) and the read-only
  signals live on `UiImageEditorController` (a `ChangeNotifier`) in Flutter, with `toPng()` in
  place of `toBlob()` (plus `toRgba()`). The picture is `image` (ImageProvider), `bytes` or a
  decoded `raster`; Angular takes `src` and can swap decoding with `UI_IMAGE_EDITOR_BACKEND`.
- **Display**: Angular puts the composed pixels in a `<canvas>` (dirty rectangles once a frame)
  transformed with CSS; Flutter keeps 256 px tiles as `ui.Image`s. `decodeImageFromPixels` reads
  raw pixels as premultiplied, so the composed straight RGBA is premultiplied first (otherwise an
  erased pixel still adds its colour); the golden caught that.

## UiTree in-place rename

`UiTree.renamable` is opt-in. The existing double-tap/F2 activation still calls `onActivate`, then
opens a widgets-layer `EditableText` with the whole 80-character label selected. Enter or blur
commits a trimmed, non-empty change through `onRename(value, label)`; Escape cancels and restores
row focus. The editor disables the row tap/drag target while it is present, so text-editing keys and
pointer input stay with the field. This mirrors `ui-tree`'s `renamable` and `nodeRename`.

The Angular library (`/home/zouriel/personal/uilibraries/angular/projects/ui`, v0.20.0) is the
source of truth. This repo recreates it for Flutter mobile. `docs/inventory.md` is the per-class
checklist (generated from the Angular source by `tool/angular_inventory.py`); this file holds the
decisions and the plan.

## Toolchain (researched 2026-10-13)

| Thing | Version | Notes |
| --- | --- | --- |
| Flutter | 3.47.7 stable (2026-10-08) | Dart 3.13.5. Installed at `~/development/flutter`. |
| JDK | Temurin 21 | Only for Gradle when building the APK. `~/development/jdk21`. |
| Android SDK | cmdline-tools, platform 36, build-tools 36 | `~/Android/Sdk`. Flutter 3.47 template: compile/target 36, min 24, AGP 9.1, Gradle 9.3.1, Kotlin 2.4. |

Flutter 3.47 facts that shape the design:
- Material and Cupertino moved to standalone packages (`material_ui` 1.x, `cupertino_ui`); the core
  SDK copies are deprecated in the November 2026 stable. **The library builds on
  `package:flutter/widgets.dart` only** (no Material import), so it is unaffected and looks like our
  design, not Material. The showcase app may use `material_ui` only where it saves real work.
- Impeller is the renderer everywhere; avoid effects that only worked with Skia.
- `MediaQueryData.highContrast`/`invertColors` are detected on Android: honour them.
- `BlockSemantics` now also blocks focus: use it for modal layers.
- Widget Previews are stable (`@Preview`), handy while building components.

## Repo layout

```
flutter/
  pubspec.yaml               # pub workspace root
  packages/zouriel_ui/       # the library (package:zouriel_ui)
    lib/zouriel_ui.dart      # barrel; also one library per area (lib/button.dart ...)
    lib/src/theme/           # tokens (generated), UiTheme, themes
    lib/src/<area>/          # components
    test/                    # widget + golden tests, mirrors lib/src
  apps/showcase/             # the showcase app (Android APK + web)
  tool/                      # generators: tokens from CSS, inventory
  docs/                      # this file, inventory.md
```

## Design decisions

**Tokens and themes.** `tool/gen_tokens.py` reads the Angular `styles/tokens.css`,
`theme-palettes.css` and `theme-dark-orange.css` and writes `lib/src/theme/tokens.g.dart`: every
`--ui-color-*`, spacing (1/2/3/4/6/8/12/20 → 4..80 px), radius, size (sm/md/lg/touch), font sizes,
motion durations and easings, for all 15 themes. `UiTokens` is a `ThemeExtension`-style immutable
class with `lerp` so theme changes animate. Nothing in a widget hard-codes a colour or spacing; a
test fails on literal `Color(0x...)` in `lib/src` outside the generated file (mirror of the Angular
style-contract spec).

**Theme access.** `UiTheme` (InheritedWidget) + `UiTheme.of(context)`; `UiThemeScope` for scoped
themes (the `ui-theme-provider` equivalent); `UiThemeController` (ChangeNotifier) = `UiThemeService`
(set/toggle, persisted by the app). `UiApp` wraps `WidgetsApp` with the theme, text direction, default
text style and focus/scroll behaviour, since we don't use `MaterialApp`.

**Fonts.** Default: the platform font (Roboto on Android), like `system-ui` on web. Dark Orange uses
its own families; bundle them as package assets (OFL fonts) rather than fetching at runtime.
Golden tests load real fonts in `flutter_test_config.dart` so goldens are readable.

**Icons.** `hugeicons` (pub 1.2.x), the same free Hugeicons set as the Angular library. Never emoji or
text glyphs as icons.

**Components API mapping (Angular → Flutter).**
- `input()` → constructor parameter. `model()` (two-way) → `value` + `onChanged` (controlled), and for
  text-like controls an optional controller. `output()` → `ValueChanged`/`VoidCallback` callbacks.
- Content projection slots (`[card-header]`) → named widget parameters (`header:`, `footer:`, `leading:`).
- Form controls (ControlValueAccessor) → controlled widgets plus `UiFormField<T>` (wraps Flutter's
  `FormField`) for validation, `disabled`, error text, label association.
- Directives (`uiTooltip`, `uiSwipe`, `uiReveal`...) → wrapper widgets (`UiTooltip(child:)`).
- CDK Overlay → `OverlayPortal` + our own anchored positioning with flip/shift (same rules as the
  Angular overlays: preferred side, flip to the opposite, keep 8px inside the screen).
- Focus trap → `FocusScope` + `BlockSemantics` + `ModalBarrier`; restore focus on close.
- Keyboard: `Shortcuts`/`Actions`/`FocusableActionDetector`, same keys as the Angular docs say
  (hardware keyboards and TalkBack still matter on Android).

**Accessibility.** Every interactive widget: `Semantics` with role/label/value/state, focusable,
visible focus ring (token), touch target ≥ 48dp on mobile (Android guideline; Angular uses 44 on
touch and 24 on desktop). Tests use Flutter's built-in guideline matchers:
`androidTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`.
Respect `MediaQuery.disableAnimations` (reduced motion), text scaling up to 200% without clipping.

**Testing (per component, before it's ticked off).**
1. Widget tests: behaviour, callbacks, keyboard, disabled state, semantics.
2. Accessibility guideline matchers (tap target, labels, contrast).
3. Golden images in dark and light themes (plus states), reviewed by eye when created.
4. A showcase page section, checked on the web build and on Android.

**Maldives theme and sea backdrops (0.31.0).** `theme-maldives.css` is generated into
`UiThemeName.maldives` like every theme; its brand colours (`oceanDeep`, `lagoon`, `coral`, `sand`,
`mist`) are nullable tokens, present only in maldives, so the sea widgets fall back to theme roles
elsewhere (`uiSeaTone`). Poppins is bundled (400–700) and picked up from the theme's font tokens.
The silhouettes come from the Angular library's shared SVGs (`projects/ui/fx/assets/maldives`):
`tool/gen_sea_shapes.mjs` turns them into `lib/src/fx/sea_shapes.g.dart` (path opcodes, no SVG
dependency, drawn with CustomPainter); never edit the generated file. Positioned web components
(`ui-wave-footer`, the decor) fill the space they are given and draw at the bottom / in their
corner, so in a `Stack` they go in `Positioned.fill`. The web's signature motion in
`theme-animations.css` had no Flutter twin; for parity in this theme the fx.css classes are now
widgets (`UiGradientText`, `UiGlow`, `UiPulse`) and only maldives' keyframes are ported (`ui-fx-tide`
as a gradient ebb, `ui-fx-shimmer` as a glow lift: Flutter strengthens the glow shadow rather than
filtering brightness). The other palettes' sheen/breathe/aurora motion is still web-only.
`[uiTide]` becomes `UiTide(index:, delay:, step:)`; its wait is the front of one controller run, so
tests never leave a timer pending.

**0.37.0 additions.** `UiSidebarLayout`: `bar`, `fill`, `scrollSidebar`, RTL (the sidebar is on the
start side through `Directionality`, `BorderDirectional` and `AnimatedPositionedDirectional`),
`UiSidebarLayout.of(context)` (an InheritedWidget with `compact`, `open`, `toggle`, `close`; the web
exposes `compact` as a readonly signal), focus back to the opener on close, and the words in
`UiStrings`. The web drawer has a "Close navigation" button that shows when focused; Flutter gives
screen readers the same control as the backdrop (a labelled button, like Material's ModalBarrier)
plus `onDismiss` on the drawer. `fill` handles the safe area itself: the page column pads top,
bottom and the far side with `MediaQuery.paddingOf`, the sidebar pads top, bottom and its own side
inside its background, and both remove those insets for their children so a nested SafeArea doesn't
pad twice. `scrollSidebar` (default: `fill`) exists only in Flutter: CSS `overflow-y: auto` never
breaks a flex child, but a `SingleChildScrollView` breaks a `ListView` sidebar, so it can be
turned off. `UiFeatureCard` (web `ui-feature-card`): Flutter has no `href`; the card is one
`UiInteractive` button named "title, action label" with the description as its hint, and the action
is only drawn. The title is a header only on a static card (an interactive card is one button
node). The surface wash is 3% of the tone (6% failed AA for primary text on lightOrange and
lightPurple); textContrastGuideline samples the card's one merged node as a whole, so a dedicated test
checks every drawn text colour against the washed surface in every theme. The action keeps to the
bottom only under a tight height (a stretched row); a loose height (Align, Center) hugs the content.
The web's `UiGoogleAuthorization` (an OAuth access token for extra scopes through Google Identity
Services' token client) has no Flutter twin: a Flutter app asks for scopes with the `google_sign_in`
package's `authorizationClient` (`authorizeScopes`), and there is no widget for the library to add.

**0.38.0 additions.** `UiFeatureCard`: `size: UiSize.sm` is now the compact tile (it counted as md
before; 16 padding, 40 badge with a `t.radiusSm` corner, 20 icon, body-strong title, `fontSizeSm`
description). `surface` is the enum `UiFeatureSurface { standard, tinted }` (web `'default' |
'tinted'`; `default` is a Dart keyword). The web `radius: boolean | 'control'` is two fields here:
`radius` (bool?, on/off as before) and `controlRadius` (bool, `t.radius` instead of `t.radiusLg`),
since Dart has no bool-or-enum union; both sides keep the corners square when `UiConfig.radius` is
off, like a text field. `trailingArrow` + `onPressed` without `actionLabel` names the one button
"title, description" with no hint (the web: `aria-labelledby` title + description, no
`aria-describedby`); on the web `trailingArrow` alone makes the card interactive, in Flutter it still
needs `onPressed`. The arrow sits at the end of the badge row in the vertical layout (the title keeps
its full width on a narrow tile) and at the end of the title row when horizontal or without an icon.
`descriptionLines` is `maxLines` + `TextOverflow.ellipsis` (web `line-clamp`). Without an action row
the card no longer wraps its content in a `LayoutBuilder` (it only decides whether the action keeps
to the bottom), so tiles can be made equal height with `IntrinsicHeight`; the look is unchanged.
Tinted colours: the fill is `lerp(lerp(surface, text, .04), tone, .08)` (neutral `lerp(surface, text,
.05)`), muted and primary words are `lerp(x, text, .25)`, the primary badge tint is 18%; the web uses
the same numbers through `color-mix` (premultiplied alpha, so translucent text-muted differs by a
hair; both suites check AA in every theme).

**0.54.1.** `UiSelectable`'s long press is one finger's gesture: two fingers resting still past the
long-press time before a pinch spread used to start selection mode mid-pinch (found on a real
two-finger pinch on the Android emulator). While a press is pending, a global pointer route (added on
the tile's pointer down, removed when that finger lifts) cancels it when any other pointer goes down
anywhere; and a press can't become a long press if another pointer was already down, known from a
shared global route kept while any UiSelectable is mounted. A screen reader's long-press action has no
pointer and still always fires. The web twin applies the same rule.

**0.54.0.** `UiMasonryGrid` (web `ui-masonry-grid`) and `UiPinch.onPinch` (`UiPinchStep { apart,
focal }`, focal = the fingers' midpoint in global coordinates; fires just before onPinchIn/Out). The
layout is the pure `uiMasonryLayout(width, ratios, columns, gap)` (plus `uiMasonryHeight`), the same
numbers as the web's and checked against the same fixture. Flutter renders it with one custom
multi-child RenderBox: each animation frame only re-lays out (no rebuild), and a tile whose size
didn't change returns from layout at once, so ~1,500 tiles stay cheap. Tiles glide from where they
are shown (mid-animation included) to the new layout, laid out at the in-between size (no scale
transform). After a pinch the enclosing vertical Scrollable is corrected so the same fractional
point of the tile under the fingers stays under them vertically (the tile changes column, so the
horizontal can't be kept); the correction is applied with `ScrollPosition.correctBy` during the
grid's own layout, the way slivers correct a viewport, so it lands in the same frame and nothing is
notified mid-build. The new extent is estimated as the old max plus the grid's growth. Tiles whose
start and end are both more than one screen outside the viewport jump. `context.uiAnimate` false
changes at once (the scroll correction still happens).

**0.53.0.** The lightbox's top bar never overflows. Its actions used to sit in a Wrap inside a Row
(Flutter) / a `flex: none` row (web), so they had unbounded width and overflowed a phone (three pills
by 27px at 360). `UiMediaAction` gains an optional `icon` (Flutter `Widget?`, as `UiSelectionAction`;
web `IconSvgObject`). Both libraries run the same sums over the bar's width: the caption and counter
keep 72px (+12 gap) when there are any; the close button (and the zoom chip, and on the web anything
projected into `[lightbox-actions]`) is fixed; then (1) every action as a labelled pill if they all fit,
else (2) every action with an icon as a round icon button (label = its semantics label / `aria-label`,
and its tooltip: `UiTooltip` on Flutter, a `title` on the web because the web lightbox is a top-layer
`<dialog>` that a CDK overlay tooltip would sit under), danger keeping the danger colour, else (3) the
first actions that fit plus a More button (`UiStrings.moreActions`) whose menu holds the rest in order.
Flutter's menu is the library's `UiMenu`; the web's is drawn inside the dialog for the same top-layer
reason (role=menu, arrows/Home/End, Escape closes the menu before the viewer, Tab and an outside press
close it; `href` actions stay links). Flutter lays round buttons out at their 48dp touch target, the
web at 38px, so the switch points differ by a few pixels.

**0.51.0 additions.** `UiSelectable` (web `ui-selectable`), `UiSelectionBar` (`ui-selection-bar`)
and `UiTaskProgress` / `showUiTaskProgress` (`ui-task-progress` / `ui-task-progress-dialog`), for an
album's long-press multi-select, share and save. Mapping:

- `UiSelectable(onTap, onLongPress)` = `(tap)`, `(longPress)`; `semanticLabel` = `label`;
  `borderRadius` (BorderRadius) = `borderRadius` (a CSS radius string). Flutter's long press is the
  GestureDetector's (it takes the phone's touch slop from MediaQuery, so a scroll view wins any drag
  and a scroll never selects) plus `HapticFeedback.selectionClick`; the web counts a 500ms hold itself,
  cancelled by 10px of movement or any scroll, swallows the click that follows, suppresses the
  contextmenu/callout (a touch contextmenu during the hold fires the long press at once) and calls
  `navigator.vibrate(10)` where allowed. Keyboard: the web's context-menu key / Shift+F10 is the long
  press; Flutter offers it as the semantics long-press action. Semantics: button + selected, and
  checked/unchecked while selecting (web: role button, then checkbox with aria-checked). A selected
  tile scales to 0.9 (`uiSelectableScale`) with a 3px primary outline and an 18% primary tint; the
  mark is 24px: a 2px on-scrim ring over a 35% media scrim, or primary with a check.
- `UiSelectionBar`: Flutter hides the toggle's sides when `onSelectAll` / `onClear` is null; the web
  can't see whether an output is bound, so it has `canSelectAll` / `canClear` inputs (default true).
  Outputs `selectAll`, `clear`, `cancel`, `action(id)`. `UiSelectionAction.icon` is a `Widget`
  (`UiIcon(HugeIcons...)`, as UiButton takes) on Flutter and an `IconSvgObject` on the web. Both go
  compact (icon buttons with the label as name and tooltip) when the labelled layout doesn't fit:
  Flutter adds up the labels with TextPainter at UiButton sm's padding; the web lays an invisible
  labelled copy out and compares it with its own width (ResizeObserver). Then the count shows the
  number alone when "12 selected" doesn't fit (read out in full either way). The count is a live
  region (`aria-live="polite"`). `danger` uses the destructive variant.
- `UiTaskProgressController` (done, total, detail, update, cancel, close) maps to the web's inputs
  `done`, `total`, `detail` and the two-way `stopping` (set by Cancel; Flutter: `cancelled`); the web
  output `cancel` is Flutter's `controller.cancel()`. `showUiTaskProgress` (a UiDialogRoute, barrier
  not dismissible, back/Escape cancel via PopScope and UiModal.onClose, closes itself on `close()`
  even before it finished opening, from under a route pushed over it with `removeRoute`) is the web's
  `ui-task-progress-dialog` with `[(open)]` (backdrop off, Escape cancels, the job sets `open` false).
  The count line is drawn in the text colour, not muted: the contrast guideline misread thin muted
  digits. New strings (both): `selectionCount`, `clearSelection`, `cancelSelection`, `taskCount`,
  `taskStopping`, with Dhivehi.

**0.50.0.** Details on the tiles (owner: the grid must show each event's details, not hide them
behind an opened view). Web: a `ng-template[uiPosterDetails]` rendered on every tile inside a
`ui-scrim` with `compact` (fade to 60% within `space8`, tighter padding); Flutter: `UiPoster.details`
inside `UiScrim(compact: true)`. With details the tile is named by its words (no aria-label /
semanticLabel), plus the mark's label. Web tiles can be links (`href`; `handleClicks` leaves plain
clicks to `select` for router navigation, modified clicks open a new tab); Flutter has no link tiles,
since a tap is the only way in. `ui-poster-view` stays for whoever wants an opened view.

**0.49.0 additions.** `UiPosterGrid` (web `ui-poster-grid`), `UiPosterView` (`ui-poster-view`) and
`UiScrim` (`ui-scrim`). The web grid steps its columns with container queries on its own width; the
Flutter grid does the same with a LayoutBuilder (`UiPosterGrid.columnsFor`), and lays tiles out with
a Wrap, so it doesn't scroll by itself (as the web grid doesn't). The web view is a `position: fixed`
dialog driven by an `open` model; Flutter's is a route pushed by `UiPosterView.show`, whose builder
gets the route's context so buttons can pop it first. The scrim is painted (clear, 60% at `space12`,
88% at the bottom), the same stops as the web's `linear-gradient`. Hover on a tile is a 2px
border-strong ring on both sides (the style contract forbids a brightness filter on the web).

**0.56.0 changes.** The owner found the 0.55.0 pair black in the light theme and too square. Now
`UiSocialButtonStyle.auto` is `light` on every theme (Apple's white-with-outline style, which the HIG
recommends on white or light backgrounds and allows on dark ones as plain white; Google's light
style, allowed on any background), and the default shape is the new `UiSocialButtonShape.rounded`:
the theme's button radius (`context.ui.radius` / `--ui-radius`, as on `UiButton`; Apple: match your
other buttons' corner radius). Height stays 40, above the app buttons' 30, because the "G" is fixed
at 20 and Apple's title must be 43% of the height. `rectangular` (4px) and `pill` remain.

**0.55.0 additions.** `UiSocialSignInButton` (web `ui-social-button`) draws the Apple and Google
buttons as one matching pair, because the owner asked for them to be the same size with their logos.
The two brand guides disagree on type (Google: 14/20 at 40 high; Apple: the title 43% of the
height), so the pair takes Apple's proportion (17/20 at 40, which App Review checks) and Google's
height, colours, 20px "G" and 12px inset (Google allows scaling the text with the button; its "G"
is never resized). Both share 4px corners (Google's rectangular; Apple: match the app's buttons), a
1px stroke (Google's colours; Apple allows a bezel stroke), and a 44px logo slot at each end so the
words centre on one line (Apple: at least 8% of the width after the title; logos may be inset to
line up). The Apple logo is Apple's own artwork this time, "Sign in with Apple - Left Aligned -
Medium" from Apple Design Resources (Logo-Sign-in-with-Apple.dmg), its path verbatim in its 31x44
box and drawn as tall as the button, as the HIG asks; Medium because its glyph (about 17 high) sits
closest to the 20px "G". `auto` is dark on a light theme (Apple black, Google dark) and light on a
dark theme (Apple white, Google light): Apple asks for black on light backgrounds and white on dark
ones. The single-provider buttons stay for apps that show one provider.

**0.48.0 additions.** `UiAppleSignInButton` (web `ui-apple-button`) draws Sign in with Apple's
button to Apple's Human Interface Guidelines: black, white or white with a 1px black outline
(`UiAppleBrand`, the second file `style_contract_test` lets use literal colours), Apple logo and
words centred together, 16 padding, 6px corners or a pill. It is 40 high, the same as the Google
button rather than Apple's 44 default, so the two line up when stacked and Apple's is never the
smaller (App Review guideline 4.8). The logo is the drawing from the MIT-licensed
`sign_in_with_apple` package, written as one SVG path in a 25x31 box (`uiAppleLogoPath`), the same
path the web twin uses; a small parser draws it (M, C and Z only). Words: 17 medium, in the system
font on iOS and macOS ('CupertinoSystemText', San Francisco), the bundled Roboto elsewhere; the web
asks for -apple-system first. `auto` is white on a dark theme, black otherwise.

**0.36.0 additions.** `UiGoogleSignInButton` (web `ui-google-button`) draws Google's sign-in
button to https://developers.google.com/identity/branding-guidelines: the colours are Google's
(`UiGoogleBrand`), the one file `style_contract_test` lets use literal colours; 40 high, 12 before
the G, 10 between G and text, 12 after (measured from the outer edge, so the 1px stroke comes out of
the padding), 4px corners or a pill. The G is Google's four-path mark from the guideline's sample
SVG, path data kept verbatim and drawn by a tiny parser (no flutter_svg dependency). The newer asset
bundle draws the G with a Figma conic-gradient `foreignObject`, which only a browser can render, so
the classic flat four-colour G is used in both libraries. The guideline now names Google Sans
Medium 14/20; the library doesn't bundle Google's font, so Flutter draws the bundled Roboto Medium
(then the app font for scripts Roboto lacks), and the web asks for Google Sans, then Roboto, then the
library font. `auto` follows `UiThemeData.brightness`. The library does not depend on
`google_sign_in`: the app wires `onPressed` to it. The web's `ui-google-sign-in` (a wrapper around
Google Identity Services' own button) has no Flutter twin: native sign-in comes from the plugin.

**0.39.1 fixes.** UiBottomSheet's `PopScope` used `canPop: !isOpen`, and a sheet with no 0 snap is
always open, so it swallowed every Back and the page could never be left (found by the Dhirumi
app). Back now only waits while there is something to undo: for a `persistent` sheet (smallest snap
above 0) that is being above its smallest snap, where Back collapses it there (`close()` goes to
the smallest snap and keeps focus); at the smallest snap `canPop` is true. Escape follows the same
rule and is left unhandled at the smallest snap, so it reaches the page. The web has no Back to
trap (the sheet never touches `history`); its Escape does the same as here.
`maxWidth` wraps the DraggableScrollableSheet in `Align(bottomCenter)` + `ConstrainedBox`, inside
the full-screen LayoutBuilder, so `room` (and the reported cover) is unchanged, the backdrop stays a
full-screen sibling, and the sides beside a capped sheet hit-test to the page (Align only tests its
child). The web gives `.sheet` `max-width` and `margin-inline: auto` (fixed with left/right 0, so
the auto margins split the rest); both are symmetric, so RTL needs nothing. Measured in Chromium at
1280 and 390 px, LTR and RTL: 560 wide at left 360, full width at 390.

**0.44.2. Glass sheet footer, early fits, one-row textarea, toast font.** Found by the Dhirumi apps. The glass
sheet footer is frosted on both sides (web: `--ui-glass-sheet-bg` and `--ui-glass-sheet-filter` on `.ft`, solid
under the same no-backdrop-filter / reduced-transparency rules as the sheet; Flutter: `uiGlassSheetTint` /
`uiGlassSheetFilter` at `UiGlassStrength.frosted`). A fit asked before the map exists is stored and applied on
ready with `animate: false` (web: when Leaflet has loaded; Flutter: `onMapReady`). The one-row textarea is
Flutter only: the web's target rule (`audit:ui`, WCAG 2.5.8, 24px) passes at 41px and the web has no 48dp
layout margin, so nothing changed there. Flutter worked its touch margin out from font size x 1.5 x
`scale(1)`; non-linear scaling, a `textStyle` height and line rounding made that too tall (as low as 40dp), so
`uiFieldLineHeight` now measures the line with the editor's forced strut and the text scaler. Toast font:
Flutter `UiToastHost.textStyle` (merged with `uiMergeFieldStyle`, drawn with `inherit: false` so an app family
isn't package-prefixed, the action label too); web `--ui-toast-font` on `ui-toast-host`, as `--ui-field-font`
on the fields. Map markers (web only): `.ui-map .ui-map-marker { position: relative }` (0.35.1, for the hit
area's `::before`) beat Leaflet's `.leaflet-marker-icon { position: absolute }`, so icons stacked in flow and
each was ~16px lower than the last; now `absolute`, lifted 12px (half the 24px box) so the dot's centre is on
the point, hit area recentred. flutter_map positions each `Marker` independently (centred), so Flutter only
gained a test.

**0.46.0. RTL completeness and built-in Dhivehi.** Decisions: (1) Direction comes from `Directionality`;
`UiApp.textDirection` (null = from the locale's language) wraps the whole app including `builder`, because
WidgetsApp's default localizations are always LTR and `dv` has no Flutter localizations. (2) `start`/`end` were
added to `UiDrawerSide` and `UiToastPosition` with `resolve(TextDirection)`; widgets resolve once and keep their
physical code. Adding enum values breaks exhaustive `switch`es in apps (the library's own and two tests were
updated). (3) `UiStrings` moved to `theme/strings.dart`, generated from the shared key table (same keys as the
web `UiStrings`, plus Flutter-only `today`, `notSet`, `chooseMonth`, `chooseYear`, `opensCalendar`,
`opensTimePicker`, `hours/minutes/seconds`, text-selection menu words, `fieldRequired`/`thisField`,
`sheetSmaller/Larger`, `navigationOpen`, `currentStep`, `upcoming`, `openImage`, `image`, `meter`, `chosenFiles`,
`slider`; reported to the web side). It has `==`, `copyWith` and `toMap`. (4) Words switch at once: the theme
tween's `transform` and `lerp` take the new strings at t = 0 (Tween.transform returns `begin` untouched at 0).
(5) `intl` has no Dhivehi, so names come from `UiStrings.months`/`weekdays` and formats from `dateFormat`
patterns; the first weekday comes from `UiStrings.firstDayOfWeek` or `intl` date symbols. (6) Typography names
bundled families with their `packages/zouriel_ui/` prefix instead of `package:`, so `UiConfig.fontFamilyFallback`
isn't prefixed too. (7) OTP cells are forced LTR (codes read left to right), as the web group's `dir="ltr"`; so is the code in
`UiCodeBlock` and `UiCodeViewer` (with its line numbers), as the web `pre dir="ltr"`.
(8) Not moved to UiStrings: form builder, workflow and canvas/sequencer editor text, window chrome
(Restore/Minimize/Maximize), file-viewer extras (Copy/Copied, Mute, Full screen, Media viewer, Current folder),
tree-table Expand/Collapse, anchor picker point names, side nav and choice grid default names.

**0.47.6. Pinch steps.** The same thresholds and rules on both sides: baseline, 1.25x out, 0.8x in, the
current distance becomes the new baseline, a third finger is ignored, a change of the measured pair starts a
fresh baseline. The web reads touch events and cancels `touchmove` while two fingers are on the host (a browser
would zoom the page); Flutter reads raw pointers through a `Listener`, where nothing needs cancelling. Only the web
follows each finger's own element, because a browser stops bubbling a touch's events once that element leaves the
document; a Flutter `Listener` keeps receiving a pointer it was hit-tested for. Only Flutter needs a global pointer
route after the first finger: a scroll view that has taken that finger ignores pointers for everything inside it,
so a second finger is never hit-tested to a `UiPinch` inside it; the route takes nothing from the arena. A scroll view
around or inside `UiPinch` may still move while two fingers are down, as Flutter scroll views do; the steps measure
screen positions, so they are unaffected.

**0.47.0. Map navigation mode and turning the map.** (1) Logic: `UiNavTracker` is the same algorithm in
both libs (local equirectangular metres around the route's first point; snapping only at or past the last place
less 50 m, so a road that doubles back doesn't pull the person back; maneuvers placed on the route in order; the
step is the last maneuver behind; time left is the current step's share plus the steps after it). The specs share
the made-up 1 km drive and assert the same numbers. Announce thresholds already passed when a maneuver becomes the
next one are marked done (the step announcement covers them). (2) Rotation: Flutter has it in flutter_map
(`camera.rotation = -bearing`, layers turned by `MobileLayerTransformer`, markers counter-rotated with
`MarkerLayer(rotate: true)`). Leaflet 1.9 has none; leaflet-rotate (0.2.8, last published 2023) needs a global `L`
and patches Leaflet's prototypes for every map on the page, so the web turns its own map pane: it is moved into a
CSS-turned wrapper about the middle of the visible part; `map.mouseEventToContainerPoint` (instance) turns pointer
positions back, so taps, the wheel, pinches and double-clicks land under the finger; the drag's `predrag` turns
the delta back; the tile layer's `_getTiledPixelBounds` (instance) and the SVG renderers' padding cover the turned
corners; markers, the pin and the area handle get the counter-turn appended to Leaflet's translate (about their
anchor). The area layers on Flutter now use unturned layer pixels (`projectAtZoom - pixelOrigin`): with the old
`latLngToScreenOffset` inside `MobileLayerTransformer` a turned map would turn them twice. (3) Gestures: the same
race in both, a 15 degree twist vs a 10% zoom vs a 30 px pan, whichever first (flutter_map's
`enableMultiFingerGestureRace`, its zoom threshold in zoom levels: log2 1.1; on the web our own race beside
Leaflet's touch zoom, which keeps the point under the fingers in place while the map turns). Without the race
flutter_map turns on any twist, so `rotatable: false` keeps the old options. Web desktop: Alt + drag (Shift + drag
is Leaflet's box zoom). (4) The arrow puck eases with the map's turn: the web updates the marker in place and
transitions its rotation on the rotor's curve; Flutter draws it turned back by the turn still to come. (5) The
compass sits in the zoom buttons' stack (a Leaflet control in their corner on the web). (6) `UiMapRoute.opacity`
replaced a CSS rule keyed on a route id so Flutter could match the dimmed way behind.

**0.47.1. Navigation view gaps (Dhirumi apps).** (1) Actions: the web takes `button[uiNavAction]` children by
content projection (the host is the native button, so `label` lands on it as aria-label; a host aria-label on a
wrapper would not), Flutter takes `actions: List<Widget>`, normally `UiNavAction`; both draw 48 px / dp round opaque
buttons 12 apart. Below the banner sits a three-column block: the inline start (48 wide) kept free for the map's
compass, the status pill centred in the middle, the stack at the inline end; it is not part of the measured banner,
so the follow point doesn't move when a status appears. Recenter stays at the bottom start. (2) Insets and safe
area: each edge uses the larger of the app's inset and the safe area (the side safe area is the larger of left and
right on both sides, as `ui-fab` does), so an app bar that already includes the status bar is not counted twice;
the bar sits on the bottom inset and pads only the safe area the inset doesn't cover. The map gets the app's start
/ end insets (the compass keeps clear of a side rail); its top / bottom stay the follow point's. The web measures
again when the insets change (moving the banner doesn't resize it, so no ResizeObserver call). (3) Maneuver words
go through `uiNavWord` (lower case, `_`/`-` to spaces). (4) Web only: the banner, tab, Recenter and action icons
reset `--ui-color-icon` and colour `hugeicons-icon` with `currentColor` at (0,2,1), beating a theme tint and an
app's `.x hugeicons-icon` rule without !important; Flutter's `UiIcon` already took an explicit colour. (5)
`bottomOffset` on `ui-fab` / `UiFabHost`, eased (Flutter `AnimatedPositionedDirectional`). Tooltips: the web action
sets `title`; Flutter has no tooltip on it (the name is in semantics).

**0.47.2. Navigation action hold, status wrapping.** (1) Hold: the web reuses `UiHoldPress` (hold-button entry) on
the native button and Flutter reuses `UiHoldActivator`, so the tap / quick-key / assistive-activation fallback and
the timing (300 ms tap, Space / Enter held) match `ui-hold-button`. Web `hold` (boolean attribute) / `holdMs` (ms)
and output `(confirmed)`; Flutter `hold` / `holdDuration` (Duration) and `onPressed`, as `ui-fab [hold]` / `UiFab`
already map. The tap fallback is `onTap` on both: on the web a function input (`[onTap]`), since a component can't
tell whether an output has listeners, and without it the library confirm dialog, created beside the button (its
host is `display: contents`, so no gap in the stack). Sliding off cancels: the web checks `pointermove` against the
button's rect (the pointer is captured, so `pointerleave` never comes); Flutter `cancelOnMoveOff` checks the
Listener's local position. Progress: a polite live region inside the button on the web, `SemanticsService
.sendAnnouncement` in Flutter, at 25 / 50 / 75 % and on an early release after a real try (not a tap). Ring: an
SVG circle (r 21 of 48, 3 wide, `pathLength` 100, dash offset transitioned linearly over the hold) and
`UiNavHoldRingPainter` (same geometry), clockwise from the top in both directions. Reduced motion: web reads
`prefers-reduced-motion` at the press (`data-still`), Flutter `context.uiAnimate`; the arc is hidden and the track
drawn whole. (2) Status: line-clamp / maxLines 2 is only the fallback; both cut to whole words with
`uiNavFitWords` and a measure (web: the clamped span's scrollHeight vs clientHeight, refitted on status, width and
font load; Flutter: TextPainter with the same style, width, scaler and direction). Radius moved from pill to
`radiusLg` (18 > 16, so one line is still a pill). The web pill shrinks to its text; Flutter's fills the middle
column (unchanged from 0.47.1).

**0.46.2. Route draw-in.** Both libs animate the route geometry itself rather than a dash offset: each frame
draws `uiMapRoutePartial(points, ease(t))` (the first fraction of the route by haversine length, ending on an
interpolated point), so the line grows correctly while the map pans or zooms mid-draw (a dash offset would be
in screen px and break on every zoom redraw). Same maths and numbers in both (`uiMapRouteDrawMs` /
`uiMapRouteDrawDuration`, `uiMapRouteEase`, `uiMapRouteLength`). Web: requestAnimationFrame outside the Angular
zone, `setLatLngs` on the existing casing and line; removal adds `.ui-map-route-leaving` (a 150 ms CSS fade) and
removes the layers on a timer. Flutter: `_RouteLayer` became stateful with an `AnimationController` per drawing
route and one per fading route (alpha on the line and casing colours); it is always in the layer list now so a
removed last route can fade. "No animation" is the same test as `fitPoints` on each side: web reduced motion
or preview; Flutter `uiFxMotion != full` (config animations off or reduced motion) or preview. Replays are keyed
on id plus exact geometry (web: a string of the coordinates; Flutter: `listEquals` on `UiLatLng`).

**0.46.3. Chat bubble side.** `mineSide: UiChatBubbleSide.right` (web `mineSide="right"`) and
`UiConfig.chatMineSide` (web `provideUiConfig({ chatMineSide })`); default `end`, unchanged. Right lays the bubble
out exactly as LTR does whatever the ambient direction: the row places it with `TextDirection.ltr`, the corners
are a physical `BorderRadius` (tucked bottom right for yours, bottom left for theirs) and the meta line is
`TextAlign.right` (the web uses auto margins, physical corner longhands and `text-align: right`; its logical and
physical corner rules are scoped to `:not(.side-right)` / `.side-right` so they never compete). The message
keeps its own direction like the web's `dir="auto"`: `uiChatTextDirection(child)` reads the first strong
character of a Text/RichText (intl `Bidi.startsWithRtl` / `startsWithLtr`) and wraps the message in that
`Directionality`; other children, or digits only, keep the ambient direction. The meta row keeps the ambient
direction. There is no chat list/thread container in either library, so only the bubble has the option.

**0.46.1. RTL fixes from the Dhirumi web app.** (1) Web: an empty `dir="auto"` field resolved to LTR, so a
Thaana placeholder sat on the left of an RTL page; the field now leaves `dir` off its native control until it has
text. Flutter's `UiFieldDirection` already fell back to the ambient `Directionality` for text with no strong
character, so only tests were added (hint `RenderParagraph` x in both directions). (2) Web: a model write of `''`
straight after typing could be skipped by the `[value]` binding; the CVA now syncs the native value when they
differ. `syncControlledValue` already compares with `controller.text`, so Flutter only gained tests. (3) Both:
`UiBadge`'s fixed 16px line clipped Thaana's below-line marks (Flutter clips at the paragraph box; the web
overflowed the pill). In RTL the badge drops the fixed line (web: `line-height: normal`; Flutter: the body height 1.45, since
`copyWith` can't unset `height`) and adds 1px below, with 20px as a minimum; both are measured by ink tests.
Flutter also does this for a Thaana label in LTR (it can read the label); the web keys on `:lang(dv)` /
`:dir(rtl)` because CSS can't see the script, so a Thaana badge in an English page needs `lang="dv"`. Chips
(26px, 1.35 line height) measured with room to spare and are unchanged.

**0.45.2. Queued Leaflet events after teardown.** The web map can unmount while Leaflet is finishing an
animated pan; its queued `moveend` used to read the cleared map field and throw. The listener now checks
that its map instance is still current, and `visibleCenter()` safely returns null after teardown. Flutter's
`UiMap` already scopes `MapController` to `UiMapState` and disposes the controller with the state, so no
Flutter runtime change or new test is needed. The Flutter version and showcase note stay aligned at 0.45.2.

**0.45.0. Compact density.** The web drives it with CSS: a `[data-density="compact"]` token block (and the
same block under `@media (max-width: 599.98px)` for `auto`), `zoom: var(--ui-density-scale)` on every
`hugeicons-icon` and on the switch track, checkbox box and radio dot, and `calc(Npx * var(--ui-font-scale))`
for text components size in px (13px and up; smaller text stays, the floor is 11px). Flutter mirrors it: the
generator reads the compact block into `uiCompactDensityTokens` / `UiTokens.withCompactDensity()`,
`UiThemeData(compact:)` applies it (keeping `baseTokens` so `UiDensityScope` can switch a subtree), `UiApp`
resolves `auto` from the view's width with a metrics observer (it sits above WidgetsApp's MediaQuery),
`UiIcon` multiplies every size by `densityScale` (so `IconTheme` sizes keep their comfortable values, like the
web zoom), and literal `fontSize: N` (13 and up) became `N * fontScale`. The Google sign-in button keeps
Google's 14px in both (branding rules). Compact sm is 24, not 22: with a mouse there is no 44px touch area, so
sm stops at WCAG 2.5.8's 24px minimum. Web only: on iOS (`@supports (-webkit-touch-callout: none)`) compact
keeps typed text at 16px, because Safari zooms into any focused field under 16px; Flutter has no such zoom.
The web segmented options and password toggle also gained hit areas that stay 24px when compact paints them
20px; Flutter's `UiInteractive` already gives 48dp.

**0.44.3. Sheet body ends at the footer (web only).** On the web a nested `backdrop-filter` inside the glass
sheet barely blurs in light themes, so text scrolling under the footer stayed readable; the web body's scroll box
now ends at the footer's top. Flutter's footer BackdropFilter blurs fully, so the Flutter sheet keeps scrolling
under its frosted footer (re-laying out the body on every drag frame would cost more than it buys).

**0.44.1. Dialogs from above the navigator (Flutter only).** `UiApp.builder` content sits above the
Navigator, so `Navigator.of` failed for a held FAB's tap confirm there. `UiApp` now keeps a navigator key (the
app's or its own) in `UiNavigatorScope`, and `uiNavigatorOf` falls back to it; confirm, modal, drawer and the
command palette use it. The web overlays are not tied to a navigator, so Angular only bumps its version.

**0.44.0. Map search area, swipe screens, top and SOS FAB.** For Dhirumi: the map is a second
screen to the right of the chat, the person widens or narrows the search area on it, the nurse app
sets her job radius the same way, and SOS floats at the top.

- Area. Both libraries draw the circle themselves rather than with the engine's metre circle
  (Leaflet `L.circle`, flutter_map `CircleLayer(useRadiusInMeter)`): the radius in px is
  `radiusMeters / uiMapMetersPerPx(center.lat, zoom)` (the accuracy halo's formula), and the handle
  sits exactly `r` px east of the centre (west in RTL), so the knob is always on the drawn edge and a
  drag's px distance from the centre maps straight back to metres. Drag radii and key steps are
  rounded (`uiMapNiceRadius`: 10 m under 1 km, 100 m under 10 km, else 1 km) so apps never get
  20437.2. Flutter's handle uses an eager recognizer (accepted on pointer down) so flutter_map's
  scale recognizer never pans under it; Leaflet's dragging is disabled for the duration of the
  handle drag. `onAreaChanged` fires on every release (unchanged included); the chosen radius stays
  drawn until the app passes a new area (as the web keeps it locally until the input changes).
- Swipe screens. Flutter: one `HorizontalDragGestureRecognizer` subclass around all screens that
  gives up once the pointer has moved more vertically than sideways (half the touch slop) and only
  starts past the slop even when it wins the arena by default (`onlyAcceptDragOnThreshold`). An
  `edgeSwipeOnly` screen takes no drags from that recognizer; an opaque 24px strip over its leading
  edge carries its own back-only one, so the map under the rest never competes. Hidden screens are
  `Offstage` (state kept, not painted, hit or read), `ExcludeFocus`, `TickerMode` off; the shape of
  each screen's wrapper never changes. The web uses `touch-action: pan-y` and pointer events (mouse
  drags swipe too), `inert` + `aria-hidden` on hidden screens and a polite live region.
- FAB. New placements top-start/center/end and bottom-start/center/end (the web keeps its physical
  values), `tone: danger` (danger fill, a 3px raised-surface ring and a 6px danger halo at 30%,
  outside the button so its size doesn't change) and an extended `text` pill. The web's
  `aboveOverlays` lifts it over sheets and drawers by z-index; Flutter has no z-index, so the docs
  say where to put `UiFabHost` (around the page, or in `UiApp.builder` to sit above routes).
- Visit UX additions (L1-L4). FAB `hold`: `UiHoldButton`'s gesture, keys and dialog moved into
  `UiHoldActivator`, which both use (the hold button's tests and golden are unchanged). `topOffset`
  is on `UiFabHost` here (the web puts it on `ui-fab`, which positions itself). Button badges reuse
  the bottom nav's badge look; the badge's own text is excluded from semantics and the name is
  "label, badgeLabel". The sheet footer is laid over the panel inside the DraggableScrollableSheet's
  builder, whose box is the live visible height, so it stays pinned while dragging; the footer's and
  header's heights are measured after layout and an open snap shorter than both is raised (indices
  are unchanged, so `snap` / `onSnapChanged` mean the same). The body (a `child`) gets the footer's
  height as bottom padding; a `builder` reads `UiBottomSheetState.footerHeight`. `insetEnd` widens
  the panel's end gutter (physical right in LTR, left in RTL).
- Web differences: hold on the web is the `UiFabHold` directive (`ui-fab[hold]`, from
  `@zouriel/ui/hold-button`, emitting `(confirmed)`), because the button entry can't import the
  dialog entry; the template API matches `UiFab.hold` here. The web also exports `uiSwipeTarget`
  and a fixed 8px swipe slop (`UI_SWIPE_SLOP`); Flutter uses the platform's touch slop from
  MediaQuery gesture settings.

**0.43.1. Map background tap.** The web `(mapTap)` and Flutter `onMapTap` report a background tap as
`UiLatLng`. Leaflet's map `click` already excludes a drag and foreground Marker clicks; flutter_map's
`MapOptions.onTap` excludes a drag and double-tap, while marker/control tap recognizers win its
gesture arena. Fixed pins, non-selectable markers and attribution explicitly consume their own tap without
gaining a semantic action. The user dot does not: its accuracy halo can be 240 px across, and a tap
there must still place the pin, so it counts as background. Preview's whole-map button stays above the engine.
In pin mode the existing pin update runs first and the background event also fires; keyboard Enter
moves the pin but is not a tap. The selected-marker and full results demos clear their card from it.

**0.43.0. Map preview, selected marker, label modes.** For Dhirumi's chat result cards (a Cards |
Map switch whose Map tab is a small still map that opens the full one).

- Preview. The web lays a native `<button class="ui-map-preview">` over the whole map (z-index above
  Leaflet's panes and controls), turns every Leaflet handler off, removes the zoom control and makes
  the canvas `inert` + `aria-hidden`; the button never cancels `wheel` and has `touch-action:
  manipulation`, so the page scrolls. Enter and Space are the button's own click (no key handler of
  ours, which would press twice). Flutter lays `UiMapPreviewButton` (a `UiInteractive`, so Enter /
  Space / focus / cursor come with it) over the map in the Stack; being on top and opaque to hits it
  takes every pointer before flutter_map could, but its only recognizers are tap (and press), so a
  drag past the touch slop goes to the scrollable around it and pointer signals (the wheel) are not
  claimed. The map below is `ExcludeFocus` + `ExcludeSemantics` and gets `InteractiveFlag.none` with
  `KeyboardOptions.disabled()`. An `IgnorePointer` around the map was tried and removed: with the
  button on top it changed nothing a test could see. Press look: an 8% text-colour wash on both (not
  the controls' 0.96 scale, which on a whole map reads as a jolt). Focus ring: the web's
  `--ui-focus-ring` written as two inset shadows (2px page colour, then 2px border-focus; `inset
  var(--ui-focus-ring)` only insets the first); Flutter draws the same as two borders.
- Selected marker. 22px dot (16 x 1.35, rounded), `locationRing` (#fff in every theme) ring, a 6px
  spread at 30% of the tone. Web: `data-selected` + `zIndexOffset` 500, `aria-pressed` true/false (none
  without a selection), updated in place by an effect, no marker rebuild. Flutter: the selected
  marker is moved to the end of the MarkerLayer list (painted last), `Semantics(selected:)` true/false
  (null without a selection).
- Label modes: `all | selected | none`; 'none' hides the selected marker's label too (the brief's
  "label always shown" is read as "in all and selected"). Hidden labels: web `data-label-hidden` +
  an explicit `aria-label` on every marker; Flutter drops the chip but keeps the Semantics label.

**0.42.2. Chat bubble in any parent.** The Dhirumi nurse web app put `ui-chat-bubble` in a column
with `align-items: flex-start/flex-end`; the host shrank to its text, the bubble's `max-width: 80%`
resolved against that shrunk host, and `overflow-wrap: anywhere` let min-content collapse to a
letter, so "okay" broke as "ok/ay" (48 px, 2 lines in Chromium at 390). Web: the host now takes the
row whatever the parent aligns (`align-self` and `justify-self: stretch`, `width: 100%`,
`min-width: 0` so a grid or row can still shrink it, `box-sizing: border-box`), and the bubble uses
`overflow-wrap: break-word` (a word breaks only where it would overflow; min-content stays whole
words). `npm run audit:chat-wrap` checks it in Chromium at 390: flex columns aligned
start/end/center/stretch, a row, a grid with `justify-items: start`, LTR and RTL, yours and theirs;
a short word on one line at its own side, a 200-character URL inside 80%. Flutter never had the
column problem (the bubble's LayoutBuilder + Align took the column's max width whatever its
`crossAxisAlignment`), but two parents broke it: an `IntrinsicWidth` threw (LayoutBuilder can't
answer intrinsic sizes), and in a Row (unbounded width) the 80% cap became infinite and a long URL
overflowed the Row by ~1300 px. The LayoutBuilder is now `_RenderBubbleRow`: the row's full width
when bounded, the bubble at most 80% of it at its inline side, intrinsic widths the bubble's over
0.8 (plus 0.01 so 0.8 x width can't round under the text's width), so an IntrinsicWidth keeps short
text on one line; with unbounded width it caps at 80% of `MediaQuery` width and sizes to the
bubble. `chat_bubble_fit_test.dart` covers each Column alignment in LTR and RTL, IntrinsicWidth
and Row at 390. There is no web equivalent of an inline-block or float parent guard: a parent that
shrink-wraps by its own rules still sizes from the text (CSS can't size a host to its text / 0.8).

**0.42.1.** From the Dhirumi nurse app, which carries workarounds for all three until this ships.

- fitPoints vs changing insets. Flutter: the route made the sheet's peek taller just as the fit
  started; `didUpdateWidget` then ran the inset pan, which stored the map's centre in px at the zoom
  of that moment while the fit's own animation went on changing the zoom, and `_onPan` unprojected
  those px at the new zoom (a short route at zoom 17 ended ~900 px off; the tests saw far worse). Now
  the last fit is held (`_fit`) and owns the camera: an inset change (or a direction change) works it
  out again for the new insets; a fit in flight is retargeted (`_flyTo` / `_flyZoomTo` swapped, its
  progress kept, so a sheet growing frame by frame doesn't restart it), one that has landed moves
  again, animated unless reduced motion. It is let go by any camera move that isn't the map's own
  (`MapEventWithMove` and the start events from a gesture, not `nonRotatedSizeChange`), `flyTo`, the
  zoom buttons and a new `center` / `zoom`. The inset pan itself no longer works in px: it keeps a
  point (`_panPoint`) and eases the shift, `move(point, zoom, offset: shift)`, so a zoom change while
  it runs can't send it to another scale; a pan already running is continued from where it got to.
  Web: the same hold (`fit`), with `applyInsets` calling `applyFit` instead of `panBy`. Leaflet's
  `_tryAnimatedZoom` silently drops a `setView` made during a zoom animation (`_animatingZoom`), so a
  refit asked for then is queued (`refitPending`) and run on `zoomend` / `moveend`. Released by
  `dragstart`, `boxzoomend`, `wheel`, `dblclick`, a two-finger `touchstart`, the arrow and +/- keys on
  the map, the zoom buttons, `flyTo` and a moving `center` / `zoom`. jsdom has no CSS transitions, so
  the web suite holds `_animatingZoom` by hand to test the queue.
- Controls. `controls` / `UiMapControl` in both: Flutter `{id, icon, semanticLabel, onPressed,
  tooltip}` (onPressed null is disabled, like every Flutter control here), web `{ id, icon, label,
  tooltip?, disabled? }` with `(controlPress)` (the library's outputs pattern; per-item callbacks in a
  bound array would be odd in Angular templates). Drawn as a column above the locate button: Flutter
  an `AnimatedPositionedDirectional` pulled out by the touch slop like the locate button, its bottom
  one button plus space2 higher when `locateControl` is on, `spacing: space2 - 2 * slop` so the
  visible gap stays 8 on touch; web `.ui-map-controls` with the same `bottom` calc plus
  `var(--ui-size-lg | --ui-size-touch) + space2` under `[data-locate]`, `inset-inline-end` (RTL-safe)
  and `gap: space2`. `UiMapControlButton` / `.ui-map-control` reuse the locate surface
  (`uiMapControlDecoration`; the same CSS values, compared by the spec). Their tooltips face into the
  map (left; right in RTL; the locate button's stays as it was). No built-in `fitControl`: the handler
  is one `fitPoints` call, and only the app knows which points and words ("Show both", "Show the
  route") it means, so a generic control is the smaller API.
- Labels near the edge. One rule in both, `uiMapLabelSide(x, labelWidth, mapWidth, rtl)`: the inline
  end (right; left in RTL, so RTL now starts on the left, mirrored) if `x + 12 + w <= width - 8` (or
  `x - 12 - w >= 8` on the left), else the other side if it fits, else the roomier side. Flutter
  measures the chip with a `TextPainter` (the label style, two lines, labelMax less the padding and
  border; `TextWidthBasis.parent` gives the same width the `Text` lays out to) and reads the marker's
  screen x from `MapCamera.of(context)`, so the chip rebuilds and re-picks as the map moves. Its
  `Marker` box is now centred on the point, `2 * (labelMax + 24)` wide, with the dot's 48dp target in
  the middle and the label on either side (it was `labelMax + 48` aligned centerRight). Web: the label
  is absolutely positioned beside the dot (`left: calc(100% + 4px)`, or `right:` under
  `[data-side="left"]`), so flipping needs no margin sums; the map sets `data-side` from the label's
  `offsetWidth` on `move`, `zoomend`, `resize` and after drawing markers. The `map_pulse` golden
  changed: its "Aminath Hassan, RN" label used to run off the right edge and now sits left of its dot.

**0.42.0.** Map routes, fit to points and map polish (Dhirumi nurse map: "detailed and easy to
navigate", the route to the patient shown from the moment she accepts).

- Routes. Flutter: a `PolylineLayer` (flutter_map 8.3.2) between the tiles and the pulse, wrapped in
  `IgnorePointer`; each `Polyline` has the tone colour, `borderColor` `mapRouteCasing` and round caps
  and joins. flutter_map paints the border as one stroke `strokeWidth + borderStrokeWidth` wide, so
  `borderStrokeWidth` is casing - line (4 = 2 each side). Widths follow the zoom through
  `MapCamera.of(context)` (`uiMapRouteWidth`: 5 over 9 from zoom 14, 60% at zoom 10 and out). Web:
  two Leaflet polylines per route (casing then line) in their own pane, z-index 420 (above overlays
  400, below the pulse 450, the dot 500 and markers 600), `interactive: false`, the colours from CSS
  (`.ui-map-route-line[data-tone]`, which beats Leaflet's `stroke` attribute) and widths set with
  `setStyle` on `zoomend`. Updates move the same layers (`setLatLngs`) on the web and rebuild the layer
  widget on the same map in Flutter. Names: one per route; the web puts `role="img"` + `aria-label`
  on the line path (the casing is `aria-hidden`), Flutter one image `Semantics` node for the layer
  with the labels joined (flutter_map has no per-line semantics). The web takes `[lat, lng]` tuples as
  well as `{ lat, lng }` (`UiMapPoint`); Flutter takes `UiLatLng`, the library's point type
  everywhere (latlong2's `LatLng` is not part of the public API).
- Route colours: new tokens `--ui-map-route-casing` (surface-raised) and `--ui-map-route-primary /
  -muted / -success / -warning / -danger`, defaulting to the theme's primary, text-muted and status
  colours. Each must hold 3:1 over the casing and over every colour covering more than 0.2% of real
  MapTiler streets-v2 / streets-v2-dark and dataviz / dataviz-dark tiles of Male and Hulhumale (zoom
  15-16) in the theme's brightness; where the theme colour didn't (lightOrange primary 2.91, maldives
  success / danger 2.96 / 2.92, the dark palettes' shared success / danger and translucent muted,
  darkPink / darkPurple primary, Winter Dark muted 2.91) the theme sets its own, the nearest lightness
  of the same hue that passes. The worst ground is streets-v2's water (84caf9) in light themes and
  its roads (365485) and grey (545454) in dark ones.
- fitPoints. One sum in both (`uiMapFitView`): Web Mercator unit coordinates, the bounds' span at zoom
  0 x 256, zoom = floor(log2(min(free width / span x, free height / span y))) clamped to 1..maxZoom
  (a whole zoom: Leaflet snaps to whole zooms anyway, and both stay identical), and the map's own
  centre = the bounds' middle less half the (left - right, top - bottom) difference of the free area
  (the insets, resolved for the direction, plus the padding). A test in each pins the same numbers.
  Flutter animates centre and zoom with one AnimationController (motionSlow, easeStandard; hence
  TickerProviderStateMixin), the web `setView` with `animate`; both jump under reduced motion or
  `animate: false`. Unlike flyTo, fitPoints animates in Flutter too.
- Marker labels: the web drops the marker's `white-space: nowrap` and gives `.ui-map-label`
  `width: max-content; max-width: var(--ui-map-label-max)` with a two-line clamp; the map sets
  `--ui-map-label-max` = min(320, canvas width - 32) from its ResizeObserver. Flutter reads the same
  from a LayoutBuilder around the FlutterMap (not around the whole widget: that hid the map's
  semantics node from `getSemantics(find.byType(UiMap))`) and sizes each `Marker` box to
  labelMax + 48. Both use `radiusLg`, which clamps to a pill on one line.
- Zoom buttons: Flutter used `UiIconButton(variant: outline)`, see-through over the tiles (the washed
  out +/- in the Dhirumi screenshot). New `UiMapZoomButton` with the locate button's decoration
  (`uiMapControlDecoration`: opaque surfaceRaised, border, shadow2), 38px / 44px on touch with the
  48dp padded target, pulled out by the touch slop so the squares stay put and 4px apart. Web: the
  Leaflet buttons go from size-md with shadow-1 to size-lg with shadow-2, as the locate button.
- The "solid darker band" under the floating panel in the Dhirumi screenshot is not in the library:
  those shots come from widget tests, where `debugDisableShadows` is true by default and every
  shadow is drawn as a hard, unblurred shape (UiOutsetShadow draws only the part outside the glass,
  so a 16px-offset hard band shows under it). Rendered with `debugDisableShadows = false` (as
  `expectThemedGolden` does) the shadow is the soft one devices draw; screenshot harnesses should set
  it false too.

**0.41.3.** From the owner's phone test of Dhirumi: "filling out fields in the bottom drawer in the
mobile app is weird cause the keyboard hides the drawer and doesnt push it up. the over the map drawer
isnt transparent in neither versions", and the nurse app's stale map insets.

- Keyboard. Root cause: `UiDrawer(side: bottom)` (showUiDrawer: the nurse app's cancel reason,
  coming form, work summary, SOS, profile forms; the customer app's medicine search) read
  `viewInsets` only for left/right drawers, so a bottom drawer stayed at the screen edge and the
  keyboard covered its fields and footer (reproduced on an API 35 emulator with Gboard, and in a
  widget test). Now it is padded by `viewInsets.bottom` and its height is 80% of the space left
  (max 320). `UiBottomSheet` in Find a nurse was checked on the same emulator with the real app (fake
  backend): it already rose onto the keyboard (the app's PageFrame lifts the body and removes the
  insets, the sheet rests on its offset footer). Web twin: `ui-drawer side="bottom"` was
  `position: fixed; bottom: 0`, behind the keyboard wherever the browser shrinks only the visual
  viewport (Chrome's default `interactive-widget=resizes-visual`, iOS Safari); it now reads the visual
  viewport as `ui-bottom-sheet` does (`--ui-drawer-keyboard`, `--ui-drawer-room`, `.on-keyboard`).
- Clear glass. 0.41.2's glass holds AA over pure white and black, which on a light theme leaves the
  backdrop range 0.87-1 under a 60% tint: over real dataviz tiles nothing showed through. New
  `glassStrength` (`UiGlassStrength.clear` default, `.frosted` = 0.41.2) and tokens
  `--ui-glass-clear-tint` 0.12, `--ui-glass-clear-blur` 3px, `--ui-glass-clear-saturate` 1.8 (root),
  per theme `--ui-glass-clear-floor` / `-ceiling`, derived `--ui-glass-clear-bg` and
  `--ui-glass-clear-filter` (the same contrast+brightness squeeze, then `saturate()`). Flutter builds
  saturate after the squeeze in one colour matrix (its rows sum to 1, so the grey offset passes).
  The ranges were solved per theme as the widest that keeps text, muted, primary, success, danger
  (4.5:1) and warning, icon (3:1) over every colour covering more than 0.2% of real dataviz /
  dataviz-dark Male tiles at zoom 15-16 (light: water d1e6e9, buildings dedede ...; dark up to
  323232). The binding colours are the status colours and maldives' Lagoon icon, tuned to just pass
  on a white surface, so light themes keep 43-57% of the map's contrast and dark ones 44-75% (frosted:
  5-17%). A strong blur would erase roads, so clear uses a light one; the contrast comes from the
  squeeze, not the tint. Light maps stay pale under any recipe that keeps those colours AA.
- Sheet cover. `UiBottomSheet` reported its cover only on snap changes (and once on first layout):
  new snaps at the same index (the nurse app's content-sized peek growing for SOS), the keyboard
  and the room changing left `onCoverChanged` stale. It now reports after every layout when the
  resting height or cover changed, once per frame and per change. The web `coverChange` was already a
  signal effect over the same inputs; a spec now covers it.

**0.41.2.** Glass bottom sheet and floating panel (Dhirumi Find a nurse, a full-screen map with the
form in a bottom sheet: "use a transparent drawer on the map"). Both libraries: `glass` on
`UiBottomSheet` / `ui-bottom-sheet` (new, default false, not driven by `UiConfig.glass`) and the
existing `glass` on `UiFloatingPanel` / `ui-floating-panel` now share one recipe, new tokens in
tokens.css: `--ui-glass-sheet-tint` (0.6) and `--ui-glass-sheet-blur` (20px) on `:root`, and per theme
`--ui-glass-sheet-floor` / `--ui-glass-sheet-ceiling`, the range every backdrop channel is mapped into
before the tint (light themes floor 0.70-0.95, ceiling 1; dark themes floor 0, ceiling 0.11-0.43).
`--ui-glass-sheet-bg` is `color-mix(surface, tint)`; `--ui-glass-sheet-filter` is `blur()
contrast((c - f) / (c + f)) brightness(c + f)`, which maps v to f + v (c - f) per channel (checked in
Chromium by pixel readback: sRGB, as modelled). Flutter builds the same with
`ImageFilter.compose(ColorFilter.matrix(diag c - f, offset f * 255), blur(sigma = blur / 2))`
(`glass_sheet.dart`); `gen_tokens.mjs` reads tint/floor/ceiling as numbers and skips the filter
string. The floor and ceiling were chosen so text, text-muted, primary, success, danger (4.5:1) and
warning, icon (3:1) hold over pure white and pure black with ~0.03 to spare; with these themes'
primary and status colours only just AA on the solid surface, the colourful light palettes end up
with a narrow range (lightPurple 0.95-1), so the map shows through faintly there. The floating panel's
glass used `--ui-glass-panel-bg` (web) and `glassBg` (Flutter), which differed and didn't hold AA over
black; both now use the sheet recipe, with the surface tint. Fallbacks: web, solid surface without
`backdrop-filter` (`@supports not`) and under `prefers-reduced-transparency: reduce` or
`prefers-contrast: more`; Flutter has no reduce-transparency flag, so `MediaQuery.highContrast` (iOS
Increase Contrast) gives the solid surface. Flutter-only: a `BoxShadow` paints under its whole box,
which darkened the map under the glass, so glass surfaces draw `shadow3` with `UiOutsetShadow`
(clipped to outside the rounded box, like CSS `box-shadow`); the pixel test caught it.

**0.41.1.** Image and PDF viewers can fill the page (Dhirumi nurse app: the payment slip "is opening
in a weird window": a fixed-height framed box with its zoom bar under it and the page empty below).
Both libraries: `fill` on `UiImageViewer` / `ui-image-viewer` and `UiPdfViewer` / `ui-pdf-viewer`.
The viewer takes the parent's height (web: `height: 100%` with the cap and spacer removed; Flutter:
`box.maxHeight`, `maxHeight` when unbounded), has no frame (PDF: radius 0, `bg` instead of
`surface`), and the controls are a pill on `glassPanelBg` with `glassBlur`/`shadow2`, centred
`space3` above the bottom plus the safe area (web `env(safe-area-inset-bottom)`, Flutter
`MediaQuery.paddingOf(context).bottom`; `viewer_overlay.dart`, not exported). The picture is fitted
into the whole stage: web `img`/`video` are `position: absolute; inset: 0; width/height: 100%;
object-fit: contain` and the pan clamp uses the contained size from `naturalWidth/Height`
(`fitContain`, the twin of `uiFitContain`); Flutter wraps the `Image` in `SizedBox.expand` (it was
`Center`, so a small picture stayed small while the clamp assumed it was fitted). That fitting applies
without `fill` too. PDF fill: each page is fitted whole into the area above the overlay (web: the
scroller's content box, whose bottom padding reserves the bar; Flutter: `overlayReserve`), zoom is
relative to that fit (100% = fitted, 40-400%), and a Fit button (`Fit page`) resets it. Web-only
changes with no Flutter counterpart needed: without `fill` the web viewers used to collapse to a
200 px stage in a parent with no definite height (`height: 100%` of auto); a stage `::before` spacer
(`--ui-image-viewer-min-height` / `--ui-pdf-viewer-min-height`, default 60svh) now gives them that
height while a parent with a height still wins (Flutter already took 70% of the screen when
unbounded and the full height in an `Expanded`). The web PDF viewer gains Ctrl+wheel and two-finger
pinch zoom (live CSS scale, one re-render on release), which Flutter had through `InteractiveViewer`,
and one render at a time (a newer render cancels the previous); the web image viewer takes `+ = - 0`
like Flutter's, and is focusable (role group, named by `alt`) in fill.

**0.41.0.** Fixed header and footer in drawers and sidebars (Dhirumi: "My nurse visits" and the
profile must stay in the viewport, not sit at the end of the chats list). Web: `ui-drawer` gets
`[drawer-header]` / `[drawer-footer]` slots (`.dh` / `.df` around `.bd`, kebab names like
`[modal-footer]`), `ui-sidebar-layout` gets `[sidebar-header]` / `[sidebar-footer]`; the aside is now a
flex column whose `.sb-bd` scrolls instead of the aside itself, with the edge padding carried in
`--sb-pt/-pb/-ps` so the safe area lands on the first and last part (`:has()` drops the body's
bottom inset when a footer follows). Empty slots are `display: none`, so nothing changes without them.
Flutter: `UiDrawer.header` / `footer` / `bodyBuilder` (`showUiDrawer(headerBuilder:, footerBuilder:,
bodyBuilder:)`, `UiDrawerPeek(headerBuilder:, footerBuilder:)`) and `UiSidebarLayout.sidebarHeader` /
`sidebarFooter`, both through an internal `UiPinnedEdges` column (not exported). Each part keeps a
1px border (no height change) coloured only while the body has content hidden on that side; both
sides measure it with the scroll fade (`uiScrollFade` exportAs + size 0 on the web,
`UiScrollFade.onEdgesChanged` + size 0 here), and the hairline's first appearance on open is drawn at
once in Flutter (later changes fade over motionFast, like the web's border-color transition).
Differences that have no counterpart: `bodyBuilder(context, ScrollController)` exists only in Flutter,
because a `ListView` must be the scroll view itself (on the web the body element scrolls and a paging
list inside it just works, e.g. with `uiIntersect`); the Flutter left/right drawer also keeps its
footer above the keyboard (`max(padding.bottom, viewInsets.bottom)`; the browser resizes the visual
viewport itself). Focus order: DOM order on the web; in Flutter each part is a `FocusTraversalGroup`
with an `OrdinalSortKey` semantics container, because reading order alone tabbed to the footer
before rows scrolled out of sight below it (a test fails without the groups).

**0.40.2.** Feature-card colours and the theme: on the web the card read the theme tokens with
`getComputedStyle` once, when `colors` was set, and again only on `data-theme` mutations; a
critical-CSS build (Angular's default) inlines only the `:root` (Winter Dark) tokens and loads the
stylesheet with the `[data-theme]` rules afterwards, so a card created in between kept the dark pair.
The web now shares `uiWatchTheme` (re-read after render and on data-theme / class / style changes up
the tree, stylesheets added or loaded, `prefers-color-scheme` changes) for the feature card, the
Google button's auto theme and the map's dark tiles. Flutter needs no change: the card resolves its
colours in `build` from `context.uiTheme` (dark = the theme surface's luminance < 0.2), which is the
`UiApp` theme from the first frame and never `MediaQuery.platformBrightness`; two tests pin it
(device dark + `UiApp(theme: maldives)`; device dark + a `UiThemeController` switched to
maldivesDark and back), and fail when the card is made to use the platform brightness.

**0.40.1.** Touch targets: `UiMapLocateButton` no longer opts out of `UiInteractive`'s touch
padding, so on touch platforms its 44dp circle gets a 48dp `UiTouchTarget` around it; the map pulls
its `AnimatedPositionedDirectional` out by `UiMapLocateButton.touchSlop` (2dp) so the circle stays at
`space8` / `space3` from the visible corner. The zoom buttons were already padded (UiIconButton). The
web gives `.ui-map-locate` and the zoom links a centred 48px `::before` under `(pointer: coarse)`
(and its coarse zoom rule now matches the base rule's `:first-child` / `:last-child` specificity,
which had kept the zoom links at 30px on touch). Attribution: the `Text` has
`textDirection: TextDirection.ltr` while its `AnimatedPositioned` corner still flips with
`Directionality`; the web sets `dir="ltr"` on Leaflet's attribution container and
`direction: ltr; unicode-bidi: isolate` in map.css (the canvas was already `direction: ltr`, so the
web was mostly unaffected; the attribute guards against app CSS).

**0.40.0 additions.** Dark tiles: one `TileLayer` whose `urlTemplate` is `uiMapTileUrl(tileUrl,
tileUrlDark, dark)` (dark = the theme's brightness), so a theme change swaps the URL on the same
layer state; the web does the same with Leaflet `setUrl` on the same layer (a new layer only when
size, offset, attribution or referrer change) and leaves the dimming filter off with
`data-dark-tiles`. `{r}`: flutter_map's `retinaMode` (server mode, `@2x`) is on when the URL has
`{r}` and the device pixel ratio is above 1; Leaflet fills `{r}` from `Browser.retina` itself. The
web's `tileSize` maps to flutter_map's `tileDimension`. The tile provider is shared by both URLs, so
`tileHeaders` (a Referer for a key restricted to a web origin) go with the dark tiles too; the web
sends the browser's own Referer under `tileReferrerPolicy`. The locate button is `UiMapLocateButton`
(UiInteractive, a circle, 38px or `sizeTouch` 44px on touch), positioned with
AnimatedPositionedDirectional at `viewInsets.bottom + space8` / `viewInsets.end + space3`; the web
is a `<button>` over the canvas at `calc(var(--ui-map-inset-bottom) + var(--ui-space-8))` and
`inset-inline-end`. "Location is off" is a `UiTooltip` (its message merges into the button's
semantics node as its tooltip) and `aria-description` plus `uiTooltip` on the web. The dot is a
MarkerLayer between the pulse and the markers whose halo reads `MapCamera.of(context).zoom`; on the
web a divIcon in its own pane (z-index 500, between the pulse's 450 and the markers' 600) redrawn
on `zoomend`. The halo sum `uiMapAccuracyPx` is the same in both (Web Mercator, 256 px at zoom 0,
rounded, clamped 28..240). The colours are new tokens (`--ui-color-location` #1a73e8 and
`--ui-color-location-ring` #fff, the same in every theme), so the generated tokens carry them.
`flyTo` moves without animation in Flutter (as `center` does) and animates on the web unless
reduced motion.

Bottom sheet: the web bug (Dhirumi, a phone browser with `interactive-widget=resizes-content`) was an
app whose snaps were sized to the window: the keyboard shrank it, the app's snaps lost a step, the
sheet's index then pointed past the end, read as height 0 (closed), went `inert`, the field lost
focus, the keyboard closed, the snaps came back and the sheet re-opened: over and over. Both
libraries now read the index clamped to the snaps, and when `snaps` changes while `snap` doesn't,
move to the snap nearest the old resting fraction and report it (Flutter through `onSnapChanged`
after the frame; Flutter used to throw a RangeError there). `expandOnFocus` raises once per field:
focus coming back to the field that raised it within 600 ms of leaving it is ignored (a Timer in
Flutter, the focus event's timeStamp on the web).

**0.39.0 additions.** The map pulse is a `MarkerLayer` between the tiles and the markers holding
`UiMapPulseRings` (one AnimationController repeating 2.4s and a CustomPainter; ring i starts i/3 of
a loop late, as the web's animation-delay, using the controller's elapsed time). It exists only
while `active`, so turning it off or leaving the page disposes its controller; with
`context.uiAnimate` false (reduced motion, or the library's animations off) the controller never
starts and the painter draws one 72px halo. The web draws the same rings with CSS animations on a
Leaflet divIcon in its own pane (z-index 450, between overlays and markers, pointer-events none).
`viewInsets` uses flutter_map's `move(..., offset:)` for centring and a pixel-space tween (one
AnimationController, `motionSlow`, `easeStandard`) for the re-centre when the insets change; the
web uses Leaflet `panBy` over 0.32s. Leaflet pans by whole pixels, so the web's reported centre is
within a pixel of the requested one. Zoom buttons zoom around the middle of the visible part
(flutter_map `move` with the offset; Leaflet's zoom control is given `setZoomAround` on the web).
The web's pin anchor was 7px below its drawn point (a 22px square turned 45deg ends 27px down, not
34); fixed there so the pin's point sits in the pulse's middle. `UiMapBlankTiles` decoded to
rgba(0, 0, 255, 0.5) and tinted every blank map; it is a transparent grey-alpha pixel now.
`UiFloatingPanel.onCoverChanged` measures the panel with a RenderProxyBox after layout (the entry
slide is a paint transform, so it never counts); the web measures offsetTop/offsetHeight with a
ResizeObserver for the same reason.

The feature card's `colors` are resolved by one function in each library (`uiResolveFeatureColors`,
`feature_colors.dart` / `feature-colors.ts`) with whole-channel rounding at every step, so both
pick identical colours (a test compares the Flutter result with values measured in Chrome).
Dark is decided by the theme surface's luminance (< 0.2) in both. Flutter takes `Color`s
(`UiFeatureCardColors`) with `tryParse` for the web's strings; the web warns in dev mode on an
invalid string, Flutter's `tryParse` prints in debug builds and returns null. `enter` is a
private `_FeatureEnter` wrapper whose Opacity/Transform shape never changes (so the card's hover and
focus state survive the end of the entrance); it starts in the first `didChangeDependencies` only,
so a rebuild or theme change never replays it. The web uses a CSS animation with `backwards` fill,
so the hover lift still works after it.

**0.35.1 fixes.** UiInteractive sets its pressed/hover/focus state through `_set`, which defers to
the end of the frame when called while the tree builds: a recognizer cancels its tap when a rebuild
disables it (a hold button disabled by its own onConfirmed with the finger still down threw
"setState() called during build"). UiMap no longer has its own focusable Focus: with two focusable
nodes the map split in two for screen readers and flutter_map's tappable surface had no name; its
key handler (Enter places the pin) now sits on a non-focusable Focus the key bubbles to. Markers
are 48dp targets centred on the dot. The web map loads Leaflet lazily and needed a destroyed-while-
loading guard; Flutter's map has no lazy load (flutter_map is compiled in), so nothing to guard.
`UiMapBlankTiles` is exported for tests without the network.

**0.35.0 additions.** `UiSize.xl` (56) is a new enum value, so every switch on UiSize handles it:
buttons, icon buttons, toggles and avatars have their own xl look; other controls take its height
with lg text. (The web keeps `UiSize` at sm/md/lg and adds `UiButtonSize = UiSize | 'xl'` for the
controls that have an xl look.) `UiHoldButton` wraps UiButton: a Listener drives the fill (outside
the gesture arena, so the button's own tap still arrives); the button's tap is the fallback that
opens `showUiConfirm` unless it ends a completed hold or a press that lasted past 300ms, which is
measured from the fill's progress so tests with a fake clock agree. Keyboard holds use the button's
FocusNode `onKeyEvent`, which runs before the button's activation shortcuts. UiButton gained
`semanticHint` for it. The map is its own library, `package:zouriel_ui/map.dart` (not exported from
`zouriel_ui.dart`), on flutter_map 8.3.2 and latlong2 0.10.1, pinned. flutter_map has no zoom
control or draggable marker: the zoom buttons are UiIconButtons, and the pin follows a pan gesture
through `screenOffsetToLatLng`. The map itself lays out LTR (tiles are physical); its controls follow
the app's direction.

**0.34.0 additions.** `UiStrings` is `UiConfig.strings` (the web `provideUiStrings`, same keys),
read with `context.uiStrings`; the web default "Click to upload" is "Tap to upload" here. The old
`UiFloatingPanel` (the menu and popover surface) is renamed `UiOverlayPanel`, because the web
`ui-floating-panel` (a card floating over a map) now has that name; no app used the old one. The
new `UiFloatingPanel` is a `Positioned`, so it goes straight into a Stack. Timeline states: the
web marks the current step with `aria-current="step"`; Flutter semantics has no such flag, so
current and upcoming items carry a hint ("Current step", "Upcoming"). `UiRowActions` is a Wrap.
Buttons, toggle and split buttons, and the switch already had `semanticLabel` here, which is what
the web's new `ariaLabel` inputs match.

**Page transitions (0.34.0).** `UiPageRoute` takes `transition: UiPageTransition` (fade, the old
default; slideFromStart; slideFromEnd). The web twin is `uiSlideTransition` on a region or router
outlet, which uses the View Transitions API: Flutter's equivalent of a view change is a route push,
so the API lives on the route. The page beneath doesn't move (the web's old view gives way by 30%),
since a route can't know whether the route covering it slides. The iOS/macOS swipe back is a
strip on the edge the page slid away from with its own HorizontalDragGestureRecognizer fed from a
Listener, as in Cupertino; `popGestureEnabled` is checked when a finger lands, not in
buildTransitions, because it turns false while a gesture runs and checking it there tore the
detector down mid-swipe. The finger drives the animation linearly until the release settles.

**0.33.1 fixes.** The field placeholder is a `Text`, which merges its style into the ambient
DefaultTextStyle; that merge re-applied the library's font package to an already resolved family
('packages/zouriel_ui/packages/zouriel_ui/Poppins', and an app's 'Faruma' fallback prefixed too). It is
now drawn with `inherit: false`. UiTextarea's text node covered only its lines (about 254x21 at one
row): UiTextEditor takes a `padding` that sits inside its own tap and semantics area, the textarea
always draws its box behind the editor, and on touch screens lays out at least 48dp tall with the box
centred (as single-line fields do). UiHint above or below never falls back to the sides of its anchor
(it slides along its side; the opposite side only when there is no room). It already followed a moving
anchor: `OverlayPortal.overlayChildLayoutBuilder` lays the hint out again whenever the anchor's paint
transform changes, which a test now covers. The web needed a frame loop for the same.

**Field slots, dir and textStyle (0.33.0).** The web `[textarea-leading]` / `[textarea-trailing]`
(and `[input-…]`) are `leading` / `trailing` widgets. UiInput puts them in a Row inside its fixed-height
frame, which on touch screens is already laid out 48dp tall, so a slot's UiIconButton gets its full
touch target. UiTextarea draws the frame behind a Row of [slot, text, slot] aligned to the bottom,
each slot as tall as the last line box; on touch screens it adds a transparent margin above and
below (`uiSlotTouchMargin`) because a hit test stops at a widget's bounds, so a 48dp button centred
on a ~40px line box would otherwise lose taps at its edges. The visible box keeps its height. A tap
on a slot's empty space focuses the field (a GestureDetector that loses the arena to any button
inside). `dir` is `UiTextDir` (ltr, rtl, auto: the first strong character, as the web resolves
`dir="auto"`), applied with a Directionality so the slots swap too. `textStyle` is merged with
`uiMergeFieldStyle`, not `TextStyle.merge`: merge keeps the base style's package and would turn an
app font like `'Faruma'` into `'packages/zouriel_ui/Faruma'`. A one-row textarea's text area is
still shorter than 48dp (as before; the slots are not).

**UiHint (0.33.0).** The web `[uiHint]` directive is a wrapper widget: `open` + `onOpenChanged` for
the model, `onClosed` for the output. It reuses UiTooltipLayout (preferred side, opposite, then the
perpendicular ones) with a 10px gap; the layout records the side and the anchor centre's offset in a
notifier the arrow painter reads, so the arrow keeps pointing at the anchor after a shift. Escape
comes from a HardwareKeyboard handler that never consumes the key (the hint never has focus), and a
tap on the anchor from a Listener, which is outside the gesture arena so the anchor's own tap still
fires. The text is set 30ms after the bubble appears, as on the web, so the live region announces it.

**Dialog close fade (0.33.0).** On the web 0.32 drawer the backdrop's short leave fade ended before
the panel's slide, Angular (22.2) dropped the leave class, and the backdrop flashed back to full for a
frame or two. Flutter routes fade the barrier with the route animation, so it can only fall during a
close (`close_flicker_test.dart` checks drawer and modal frame by frame). UiBottomSheet's backdrop
used to vanish at once; it now fades out and stays mounted at 0, ignoring touches.

**Maldives Dark (0.32.0).** The web's `[data-theme="maldives-dark"]` (a second block in
`theme-maldives.css`) is `UiThemeName.maldivesDark`: `gen_tokens.mjs` camelCases a hyphenated web
name for the enum value. It has maldives' full token set, the brand tokens included, with values
for a dark page (`oceanDeep` is the light Foam ink, `mist` the night canvas), and the same sea
signature motion (`_seaMotion` in `fx/utilities.dart`). `UiSeaSurface` still scopes `maldives` by
default; pass `theme: UiThemeName.maldivesDark` (or `null` to follow the app) for the night sea.

**Theme icon colour (0.31.0).** The web's `--ui-color-icon` is `UiTokens.icon`, set only by maldives.
On the web one global rule colours every `hugeicons-icon` with it and filled or state-coloured
components reset it to `currentColor`; here `UiApp`/`UiThemeScope` default `IconTheme` to
`icon ?? text` and the neutral slots (ghost and outline buttons, inactive nav/tab/segment items,
input adornments, list, menu and palette icons, empty state, stat card) use `icon` too, while
filled, selected, danger and toned ones keep their foreground. `UiThemeController.maybeOf(context)`
(provided by `UiApp`) is the twin of injecting `UiThemeService`. `UiSectionLabel` has the web's
`variant` (`auto` = bracket on Dark Orange, eyebrow elsewhere).

## What maps how (from inventory.md)

- **Port 1:1:** buttons (button, icon, group, segmented, toggle, split, dropdown, FAB), every form
  control, combobox/multi-select, date/range pickers + calendar, alert, badge, chip, avatar(+group),
  card, stat card, accordion, list, table, tree, tree table, timeline, description list, code block,
  progress bar/circle, meter, spinner, skeleton, divider, text, link, kbd, tabs, stepper, pagination,
  breadcrumbs, bottom nav, side nav (as drawer content), navbar (app bar), anchor nav, tooltip,
  popover, menu, modal, drawer, bottom sheet, confirm dialog, toasts, snackbar, backdrop, empty state, result,
  carousel, gallery, image picker, file viewers (image/video/audio/text/code/PDF), FX (reveal,
  marquee, split text, drift, glyph field, grain, intro loader, scroll progress, magnetic → press
  tilt), theme service/provider, config.
- **Already native in Flutter (thin wrapper or docs only):** click-outside (TapRegion), intersect
  (visibility via scroll notifications), infinite scroll, virtual list (ListView.builder), ripple,
  resize observer (LayoutBuilder/SizeChangedLayoutNotifier), copy (Clipboard), draggable/resizable
  primitives, scroll area.
- **Mobile adaptation:** context menu → long-press menu; menubar → overflow menu in the app bar;
  command palette → full-screen search sheet; splitter → tablet only; cursor FX → not applicable
  (touch has no cursor), replaced by touch feedback.
- **Tablet / later phase:** window system (floating windows), design tools (transform box, path
  editor, sequencer, scrubber), file explorer split view, form builder editor UI.
- **Form builder:** the engine (definition schema, conditions, calculations, validators, formats,
  diff/lint, option sources incl. HTTP) ported to pure Dart with the **same JSON**; the renderer as
  widgets. Shared fixtures: JSON definitions + answers + expected results exported from the Angular
  specs, run by both test suites so the two stay identical.
- **Workflow builder:** see `docs/WORKFLOW.md`. The model is typed views (extension types) over
  the spec JSON instead of classes with `extra`, because the definition helpers are spread-based
  and must keep object identity exactly like `definition.ts` (`identical(next, def)` means "no
  change"); unknown keys survive by construction. The lifecycle layout runs the shared
  `layout.json` fixtures. `optionLabel` is `wfOptionLabel` here (the form engine already exports
  an `optionLabel`). There is no DI: every runtime widget takes `api`.

## Phases

1. Foundation: workspace, token generator, themes, `UiApp`, test harness (fonts, goldens, a11y
   helpers), showcase shell (navigation, theme picker), APK build pipeline, Telegram delivery.
2. Everyday components, one by one, each with tests + goldens + showcase section.
3. Overlays and dialogs.
4. Data display and navigation.
5. Media and file viewers.
6. Form engine + renderer (shared JSON), then builder for tablets.
7. FX and tablet extras.

Progress is tracked by ticking `docs/inventory.md`.

## Badge tiers (0.47.8)

`UiBadge(tier: UiBadgeTier.gold | platinum)` is the web's `tier="gold" | "platinum"`. It is a separate
input rather than two more `UiStatus` values: a tier isn't a status, and `UiStatus` is switched on
exhaustively by chips, progress and apps. The metals are tokens (`--ui-tier-*`, `--ui-gradient-tier-*`)
set once for every theme. The sheen runs at 90deg because `UiGradientSpec.toGradient` maps angles through
alignment space, which only equals the CSS angle on a square or straight across.

## Plans: premium tier, tier buttons, plan card, grid and comparison

`UiTier` is a typedef of `UiBadgeTier` (now `gold | platinum | premium`), the web's `UiTier` alias of
`UiBadgeTier`. Premium is a violet metal (`--ui-tier-premium*`) with white text; its edge is the lighter
violet so it stays 3:1 on dark pages (gold's and platinum's edges are darker). `UiButton(tier:)` is the
web's `ui-button [tier]`: hover washes the sheen with 35% of the light stop, press with 45% of the base,
so every state stays between the two AA-checked stops; the focus ring is the tier edge over a page-colour
gap (`uiTierFocusRing`). Platinum's hover sweep is a CustomPainter band (the web animates a
background layer), off when `context.uiAnimate` is false.

`UiPlanCard` = `ui-plan-card`; the web's `[plan-action]` / `[plan-fineprint]` slots are `action` /
`fineprint`. The highlight's second border pixel is a `foregroundDecoration` (the web's inset ring), so
content doesn't move. `UiPlanGrid` = `ui-plan-grid`: the web uses CSS grid auto-fit with a 288px
minimum (one column under 600, two under 912, three max); Flutter picks the same counts from the width
and makes each row an `IntrinsicHeight` Row so cards share a height. `UiPlanCompare` = `ui-plan-compare`
(`plans`/`rows`/`highlight` as `UiPlanColumn`/`UiPlanRow`); the web uses a `<table>` with a sticky first
column, Flutter one horizontal scroll view whose rows are built in the opposite text direction with the
label cell last (so it paints over the cells sliding under it) and translated by the scroll offset.

## Messenger buttons, contact channels, phone input, table cells (0.57.0)

`UiMessengerButton` = `ui-messenger-button`. The brand fills, inks and logos are the only literal colours in
`messenger_button.dart` (allowed by `style_contract_test.dart`, like the sign-in buttons). The logos are the
brands' own SVG path data, copied verbatim by a script into `uiMessengerLogoPaths` and drawn with
`uiParseSvgPath` (`core/svg_path.dart`: absolute and relative M L H V C S Q T Z, implicit repeats,
exponents, run-together numbers; no arcs), so there is no SVG dependency; a test compares the strings with
a copy of the downloaded data (`test/button/fixtures/messenger_logos.json`). Logo boxes are 22, Telegram 28
(its plane fills half its disc); Telegram's fill gradient has its stops at the logo box's top and bottom
edges (`UiMessengerBrand.fillGradient`), so disc and button are the same blue. Web `compact: boolean |
'auto'` is the enum `UiMessengerCompact { off, on, auto }`; web `disabled` is `onPressed: null`; `ariaLabel`
is `semanticLabel`. auto shows the label exactly when it fits in full (padding + logo + gap + the label's natural width
from a TextPainter at the current text scale + padding, `labelledWidth`), else the logo alone, never an
ellipsis; it reads its width with a LayoutBuilder (the web measures with a ResizeObserver), so only auto
is barred from intrinsic sizing; off and on work in a `UiTable` cell. The tick ring is a 2px
spread shadow outside the 18px disc (the web's `box-shadow: 0 0 0 2px surface`); the badge is IgnorePointer
+ ExcludeSemantics, and its meaning goes into the button's name.

`UiContactChannels` = `ui-contact-channels`. The web uses one CSS grid; Flutter measures the label column
(max(64, widest label) with a TextPainter at the current text scale) and lays each row out as a Row, since
only the email row has a status cell (the number and messenger rows span value + status, as on the web).
The error line sits 4px under the email row (the web's negative margin against the 8px row gap).
The messenger row never mixes names and logos: a LayoutBuilder gives each button its equal share of the
width, and the row is labelled only when every visible button's `labelledWidth` fits that share, else
every button is icon-only (a standalone `compact: auto` button decides for itself).

`UiPhoneInput` = `ui-phone-input`. `phone.dart` mirrors the web's `phone.ts` function for function
(`uiPhoneSplit`, `uiPhoneNational`, `uiPhoneE164`, `uiPhoneSearch`, ...); `phone_countries.dart` is
generated by the shared `tool/gen_phone_countries.mjs` (never edit by hand). A non-'0' trunk ('1', '8') is
stripped when at least 10 digits follow it. Flags are built from regional indicator code points at run
time; test goldens show them as boxes because the test font set has no emoji font. The web's
ControlValueAccessor is `value` + `onChanged(String?)`; inside `UiFormField` the label names the number field.
The value from outside is only written back into the field when it differs from the last value the
widget sent, so typing isn't reformatted under the caret.

`UiColumn.cellBuilder` = the web's `<ng-template uiCell="key">`: the builder replaces the formatted text
inside the usual cell padding and alignment (with the cell's text style as the default); sorting still
reads `value`.

## Messenger size sm, contact row, messenger switch (0.58.0)

`UiMessengerButton(size: UiMessengerSize.sm)` = `size="sm"`: since 0.58.1 a 28px painted box in every theme (logo 16,
Telegram 20; Telegram's gradient band is still the logo box; a 12px badge at -4/-4 with an 8px tick; labelled sm has 8
padding, a 6 gap and 13/18 words) inside an invisible 44x44 hit area (0.58.0 had 32 / 18 / 23 / 14). The web puts the hit
area in a `::before` that takes no layout; Flutter can't hit-test outside a box's own bounds, so sm lays out as 44x44
(`UiTouchTarget`, key `ui-messenger-hit`) with the 28 box centred, and sm opts out of the usual 48 touch padding (it is
under Android's 48dp guideline, by design and as the web). A long press never presses the button: with a tick label UiTooltip's own long press
wins the gesture; without one, a GestureDetector with an empty onLongPress does. One side effect: a competing long press
makes Flutter delay the tap-down (the press veil) by kPressTimeout, 100ms, as InkWell does. No app is hidden on any
platform; a test renders all three on android, iOS, macOS, windows and linux.

`UiContactChannels`' messenger row is now sm, icon-only and left-aligned. Since 0.58.1 the painted boxes are 8 apart, so
neighbouring 44 hit areas overlap by 8: the buttons sit in a Stack at a 36 pitch, each in a `_HitBand` that takes hits only
up to the middle of each overlap (4 in from a shared edge), so a tap inside a painted box always reaches that button and the
gap splits evenly (in RTL too). The row starts 8 before the value column so the first painted box starts exactly on it, and
it is translated up 4 so the boxes sit 4 below the row's top (the web's padding-top 4 for the badges); the translation is
the outermost widget, because a Transform doesn't check its own bounds when hit-testing while a Padding would drop the top 4px. The equal-width / labels-fit logic for the row is gone; `compact: auto`
and `labelledWidth` stay on the button.

`UiMessengerSwitch` = `ui-messenger-switch`. Controlled (`value` + `onChanged`), the web's `model()`. The pill is built
from FocusableActionDetector + GestureDetector + one Semantics node (button, enabled = !disabled, label "label, sublabel",
hint `messengerSwitchHint`, onIncrease/onDecrease to step) rather than UiInteractive, because a disabled pill must stay
focusable and keep its arrow keys (UiInteractive's disabled state drops focus). The swipe is the GestureDetector's
horizontal drag: on end, |dx| >= 40 and |dx| > |dy|, or a fling >= 300 px/s the same way. The fill is painted (so
Telegram's band follows the pill's real height, which grows when the label wraps) and cross-fades from the previous app
over motion-base; the content is an AnimatedSwitcher keyed by app, the new content sliding 16px in from the side it comes
from (the shorter way round decides the side) while the old one fades. The label may take two lines (the web uses
`text-wrap: balance`, which Flutter has no twin for, so the break falls where the line fills); the sublabel keeps to one.
The dots are radios (`inMutuallyExclusiveGroup`, checked) in a group named `messengerChannel`; arrow keys on a dot move the
choice and the focus with it. Dots: a 20px brand disc with the logo at 16 (Telegram: its own disc logo at 20) in a 28 target.

## Filter (0.59.0)

`UiFilter` = `ui-filter`, `UiFilterChips` = `ui-filter-chips`, with the parts `UiFilterButton`, `UiFilterPanel`,
`UiFilterFooter` and the helpers `uiFilterCount`, `uiActiveFilters`, `uiFilterPrune`, `uiFilterToggle`, `uiFilterSet`,
`uiFilterRemove` (same names and rules as the web). `UiFilterValue` is `Map<String, List<String>>` (the web's
`Record<string, string[]>`); `value` + `onChanged` replace the web's `model()`. Under `narrowAt` (600) the panel is a
`UiBottomSheet` on a `UiDialogRoute` with the sheet transition (the way an app's own report sheet is built), snaps
`[0, 0.85]`, the footer pinned; the route can't see the widget's later props, so `UiFilter` keeps a `ValueNotifier` of
sections/value/resultCount that it updates after each build (never during one) and the sheet listens to it. Wider, it is
a `UiAnchoredOverlay` under the button, 340 wide, max 560 or 70% of the height, focus moved into it so Escape closes it.
Rows are `UiInteractive` (checked state, not a button) with `UiCheckMark` / `UiRadioMark`, 44 tall painted (48 to the
touch); the web uses native checkboxes/radios in a fieldset. The button is `UiButton` with the 0.44 count badge, tone
primary, read as "Filter, 2 on" (`filterOn`).

## UiContactChannels compact layout (0.60.0)

`layout: UiContactLayout.compact` (web `layout="compact"`) is the phone card: no label column; each contact is one line of a
16px muted icon (Mail01, SmartPhone01), 8, the value (one line, ellipsis, full text in a tooltip, and the visible word gone so
screen readers hear "Email, aisha@example.com"), 8, then its state right after the text (a loose Flexible, so the state
follows the text and the text only shrinks when it must). The number line ends with the small messenger buttons at the inline
end (an Expanded holding the start-aligned number, since a loose Flexible beside a Spacer leaves half the free space unused,
which a 1440 test caught); when the number's natural width (TextPainter, current text scale) + 8 + the buttons doesn't fit
after the icon, the buttons go on their own line at indent 24. Lines are min 28 high, 8 apart; the email error sits 4 under
its line. Block height for email + number: 64.

The lines stay 28 although the buttons' hit areas are 44 (and a small UiButton's touch target 48 on phones): `_SlopBox` lays
out at the painted size and takes hits over its child's whole area, and the block's root `_SlopRoot` sends a hit that lands in
a slop box's area but outside the 28px line holding it (which only takes hits inside its own bounds) straight to that box. The
messenger stack's overlapping hit areas still split down the middle (`_HitBand`). Both layouts share `_buttonStack`. The
compact layout measures its width with a LayoutBuilder, so it can't sit inside intrinsic sizing; `columns` is unchanged.

## UiTree for layers panels, UiDeviceFrame zoom (0.65.0)

UiTree: `UiTreeNode.muted` (label in `textMuted`) and `container` (accepts drops with no children). `multiple` +
`selectedValues`/`onSelectedValuesChanged` (web `[(selectedValues)]`); modifier taps read `HardwareKeyboard` (Ctrl/Meta
toggle, Shift range from the last plain or toggled tap); Space toggles through a `_ToggleIntent` shortcut on the row's
`UiInteractive`, Enter still selects only. `expanded`/`onExpandedChanged` (web `[(expanded)]`, string[] there, Set here);
null keeps the old internal state from `initiallyExpanded`. `trailingBuilder` is the web's `ng-template uiTreeNodeEnd`:
it sits beside the row's `UiInteractive`, not inside it, so its controls are separate semantics nodes and their taps never
reach the row; the row's background, hover and keyboard focus ring are therefore drawn by an outer box (MouseRegion,
Listener for pressed, the row focus node + `uiFocusVisible`), which is pixel-identical to before for rows with no
trailing content (the `data` golden is unchanged). `reorderable` + `onMove(UiTreeMove)`: mouse/pen drag through a pan
detector limited to those devices (4px threshold of our own; a pan that never passed it is treated as a tap), touch
through long-press then drag, so the list keeps scrolling under a plain finger drag; drop target found from each row's
render box. Alt+Up/Down moves among siblings. `onActivate`: a second press on the same label within
`kDoubleTapTimeout` (a raw Listener plus a timer, not a double-tap recognizer, which would delay every single tap), or F2.
Not ported: screen-reader Move up/Move down custom actions (would need new UiStrings in both libraries).

UiDeviceFrame: `zoom` (0.25–8) multiplies the fitted scale; `onScale` reports the drawn scale, `onFitScale` the fit.
Above zoom 1 the frame sits in a horizontal + vertical `SingleChildScrollView` pair (optional controllers) with a
viewport-sized minimum and centring, so an axis that still fits stays centred. The web exposes `pointAt` /
`scrollPointTo` for zooming around the cursor; Flutter has the static `UiDeviceFrame.anchoredOffset` per axis instead.

## Navy, the liquid themes and legacy themes

**Navy replaces Winter.** The web's default `dark` / `light` are now Navy (`navy-dark` / `navy`), and
`winterDark` / `winterLight` are deprecated aliases of the same CSS blocks. `gen_tokens.mjs` resolves
all of them, so `UiThemeName.dark`, `.navyDark` and `.winterDark` (and the light three) carry identical
tokens; the token map is const, so they are the very same `UiTokens` object (the roster test checks this
with `identical`). New enum values are appended (navy, navyDark, the twelve liquid themes, winterDark,
winterLight) so the existing indexes keep their meaning. The winter names carry a doc comment, not
`@Deprecated`, so apps get no analyzer warnings.

**Kept themes stay exactly as they were.** The generator resolves each theme as an island under an
un-themed root, so the few tokens darkOrange, maldives(-dark) and the legacy skins never set came from
the Winter Dark root block (the frost and snow gradients, and for five dark skins glassBg and
glassBorder). Those four are pinned to their Winter values in the generator, and the liquid colours are
left unset for these themes (on the web a page in them has none; the backdrop falls back to bg,
secondary and primary). A diff of every kept theme's tokens before and after shows no change.

**Current and legacy.** `uiCurrentThemes`, `uiLegacyThemes` and `isLegacyTheme` mirror the web
`UI_CURRENT_THEMES`, `UI_LEGACY_THEMES` and `isLegacyTheme`, in the same order. `uiToggledTheme` (used by
`UiThemeController.toggle`) flips dark/light and every built-in `x` / `xDark` pair, as the web `toggle()`.

**The glass rim.** The web draws `--ui-glass-highlight` as two inset box-shadows; `BoxShadow` has no
inset, so `UiGlassRim` paints them: the edge band (the box minus itself 1px smaller) and the top band
(the box minus itself moved 1px down), inside the border (`inset` is the border width). One difference:
CSS paints inset shadows under the content and Flutter paints the rim over it, so on a window the top
band shows over the title bar's opaque strip (1px, only in the liquid themes). When both colours are
transparent (every non-liquid theme) it returns its child, so goldens of other themes do not change.

**UiLiquidBackdrop.** The web pools are 90vmax / 70vmax discs at fixed offsets drifting by transform;
here vmax is the larger side of the backdrop's own box (the web's is the viewport). A rotated disc looks
the same, so the keyframes' rotation is left out. The CSS `blur(48px)` is a Gaussian sigma of 24.
`ease-in-out infinite alternate` is a cosine 0-1-0 over the duration each way. At rest (reduced motion,
animations off) it paints the keyframe-free positions and opacities, as the CSS does with `animation:
none`. There is no `fixed` input: put it in `Positioned.fill` behind the content (the showcase shell
does, in the liquid themes).

**Brand label.** `UiTokens.gradientBrandContrast` (the web `--ui-gradient-brand-contrast`) labels brand
buttons and their hover wash when a theme sets it, else `primaryContrast`.

**Shutter loader (0.72.0).** Drawn in the 10-unit box of the web SVG and scaled to `size`, so the
stroke widths (ring 1.1, blades 0.75) scale too. One `AnimationController` loops 2.1 s; the blade
distance is computed per frame from the same burst formula as the web (`uiShutterClosedAt`). Under
`context.uiAnimate == false` the blades stay open and the whole mark fades 1 -> 0.55 -> 1 through a
saveLayer (so joins don't darken), the web's opacity pulse. `UiSpinner` is now a stateless switch:
with `UiConfig.spinner == shutter` it returns a `UiShutterLoader` with the same size, colour, label
and decorative; `strokeWidth` applies to the ring only. With `still: true` the controller never
starts (no ticker, no reduced-motion pulse); a `UiShutterLoaderController` (ChangeNotifier) exposes
`play()` to match the web's `play()` method, running `forward(from: 0)` once, resetting to rest on
completion and calling `onCycleEnd` (matching Angular's `cycleEnd`).

**Overscroll and pull to refresh (0.72.0, Flutter only).** Both read scroll notifications, never a
gesture recognizer, so nothing competes with the content's gestures. The pull is the finger's travel
past an end: `OverscrollNotification.dragDetails` on clamping physics, `ScrollUpdateNotification`
while the position is past its ends on bouncing physics; flings and their bounces don't count. The
ball's drop is `110 * (1 - exp(-pull / 70))`; it springs back over 300 ms (instantly with motion off).
`UiShutterOverscroll` asks above with an `OverscrollIndicatorNotification`, like the platform
indicators, so `UiPullToRefresh` disallows the leading one and only one ball shows. The refresh starts
when the pull crosses the threshold (iOS-style, while the finger is still down), not on release; the
same drag can't start a second. With `UiOverscrollStyle.platform`, Android now gets the
`StretchingOverscrollIndicator` the UiScrollBehavior comment always promised (it fell back to the
glow before). The "Refresh" semantics action uses a new `UiStrings.refresh` key (Flutter only).

**Avatar tag (0.73.0).** `UiAvatarTag` takes an `ImageProvider` (`image`) where the web takes a URL
(`src`), as `UiAvatar` does. The fallback letter is the `Image.errorBuilder`, so a new `image` tries
again without state. The plain variant's 1px edge is a foreground `DecoratedBox` border, so it
takes no layout space, like the web's inset box-shadow, and both variants are the same size. The
name is a `Flexible` single-line `Text` with an ellipsis inside a `Row(mainAxisSize: min)`: it hugs
a short name and ellipsises within whatever width the parent gives. Read as one image node
(`Semantics(image: true, excludeSemantics: true)`), the web's `role="img"` with `aria-label`.

**Poster corner (0.74.0).** Something small over each poster's top-start corner (owner: a venue's
avatar tag belongs on the picture's top-left, not in the details). Web: a
`ng-template[uiPosterCorner]` (context: poster and index, as `uiPosterDetails`) in a `.corner` span
at `top`/`inset-inline-start: space2`, `max-width: calc(100% - 2 * space2)` (less 10px + space2 more
when the tile has a `mark`, so it stops before the dot), `pointer-events: none`, and the tile gets
`isolation: isolate` so its `z-index: 1` stays inside the tile. Flutter: `UiPoster.corner`, a
`PositionedDirectional(top, start, end)` with the same insets wrapping
`IgnorePointer(Align(topStart))`, the last child of the tile's Stack so it paints above the picture
and the details. Both sit inside the tile's clip and focus ring, and are read with the tile when it
has details (named by its words); without details the tile's label stands alone, as before.

**Poster action (0.77.0).** One small action of a tile's own at its picture's top-end corner (owner:
a "View invite" eye on invites.blog's Hosting tiles). Web: a `ng-template[uiPosterAction]` (context:
poster and index) rendered in a `.top-end` div that is a sibling of the tile's `<a>`/`<button>` in
the `li` (now `position: relative`), never inside it: nested interactive content is invalid and its
clicks would navigate or select. `.top-end` is `top`/`inset-inline-end: space2`, a flex row with a
`space2` gap and `pointer-events: none`; the `.action` span inside takes pointers again and is the
round backdrop (`--ui-media-scrim` at 55%, pill radius) that sets `--ui-color-text`,
`--ui-color-icon` (on-scrim), `--ui-color-surface-hover` and `--ui-radius` (pill) for the ghost
`ui-icon-button` inside. With an action the mark's dot leaves the tile and sits in the row before
the action (`.top-end .dot { position: static }`, which outranks `.dot` under emulated
encapsulation). The corner reserves `space2 + --ui-size-md` (plus `space2 + 10px` with a dot) at the
end. Flutter: `UiPoster.action`; the tile becomes `Stack([tile, PositionedDirectional(top, end,
Row([dot, gap, backdrop]))])`, so the action is outside the tile's `UiInteractive`. On touch
platforms an icon button pads its layout to 44 (`UiTouchTarget`), which would make the backdrop a
44 disc; the backdrop is a small render object that sizes itself to the button's visual
(`RenderUiTouchTarget.visualRect`, added for this) and lets the padding overflow, like the web's
`::before` hit-slop, and `_HitPastEdges` lets taps on that overflowing padding through the row. The
backdrop scopes a `UiTheme` with the same token overrides as the web.

## 0.78.0: sortable pieces (UiSectionList, UiReorderGrid, UiHandleField, UiThemeSwatch)

- `UiSectionList` builds on the widgets-layer `ReorderableList` with `ReorderableDragStartListener` on the handle, so a
  drag starts at once and uses the device's touch slop from MediaQuery (it wins over the page's scroll; a swipe on the
  rest of the row scrolls). It sizes itself (shrinkWrap) inside the page's own scroll view. The web uses CDK drag-drop.
- Names wrap to two lines; the "Hidden" badge sits under the text; the row icon is left out below 360 wide (the web
  decides by the list's own width, Flutter by the screen's).
- No pressed state on the eye: its name already changes between "Hide X" and "Show X" (as on the web).
- `UiReorderGrid` lays tiles out itself (a Stack of keyed `AnimatedPositioned`, so the long press that picked a tile up
  survives the tile moving to the top of the paint order) and scrolls the page with `EdgeDraggingAutoScroller`.
  `tileBuilder` lets an app draw its own cached picture; the web takes `src` only.
- `UiThemeSwatch` takes colours (`UiThemeSwatchColors.fromCss` reads `#hex`), not a theme name: the server sends the
  preview colours for its own named themes.

- `UiFileUpload` picture mode (0.79): the web `preview` URL is an `ImageProvider` here (`preview`), `previewAlt` is
  `previewSemanticLabel`, `previewFit` is a `BoxFit`, `previewAspect` ('16 / 9') is `previewAspectRatio` (a double),
  and `removable` + `(remove)` collapse into `onRemove` (set = Remove button shown), like other web outputs.

- `UiColumn.minWidth` (0.81) is a `double` (logical pixels); the web takes a CSS length (`'9rem'`). `nowrap` is the
  same on both. Long headings wrap on both since 0.81.
- `ui-list-item`'s trailing slot became a flex box on the web in 0.81 (a block slot put a trailing icon on a text line
  box, so rows with a chevron were 4px taller). Nothing to port: `UiListItem` lays its row out with a `Row`, which has
  no line boxes.

## 0.83.0: UiBarChart

- Drawn with positioned boxes (not a CustomPaint), so tests read each bar, label and gridline as a render object by key
  (`ui-bar-chart-bar-<category>-<series>`, `-label-<i>`, `-tick-<i>`, `-grid-zero`, `-tip`, `-scroller`, `-plot`).
- The web `ariaLabel` is `semanticLabel`; `categorySelect` is `onCategorySelect`; `formatValue` takes a `num`. The default
  format is intl's `NumberFormat.decimalPattern()` (the web uses `toLocaleString()`).
- Screen readers: the web has a visually hidden table plus a live line for the arrow keys. Flutter has no hidden table;
  the chart is one semantics node named by `semanticLabel` whose value is one category with its numbers ("Feb: Income
  50, Spending 75"), with increase / decrease to move between categories and tap to choose one. One node rather than one
  per category keeps the tap target large (a 14 wide band would fail the 48dp guideline).
- The plot is a horizontal `SingleChildScrollView` with `reverse: true`, so it opens at the latest category and stays
  there when resized (the web sets `scrollLeft` after render). A sideways drag scrolls the plot; a vertical one goes to
  the page (tested with a phone's 8dp touch slop).
- Hover is mouse only (`MouseRegion`); a tap shows the panel and chooses the category; a tap outside puts it away
  (`TapRegion`). Keyboard focus (Tab) starts at the chosen or the latest category, as on the web.
- Series colours are `t.chart1..4` from the generated tokens (`--ui-chart-1..4`). No forced-colours variant: Flutter has
  no such mode; `MediaQuery.highContrast` is not handled.
- Under RTL the bands, the bar order inside a group and the y axis mirror.

## Form builder schema 2: localized text

- The web `UiFbLocalizedText = string | Record<string, string>` is `UiFbText` here (`engine/schema.dart`), a small
  immutable class holding either a `plain` String or a `map` of locale code to text. Dart has no union types, and a
  bare `Object` would push `is String` / `is Map` checks into every renderer and editor call site. A class keeps the
  JSON shape exact (`UiFbText.fromJson` reads a string or an object, `toJson()` writes it back as the same kind, key
  order kept, input and output maps are copies), has value equality (the editor compares texts) and costs one
  object per text. `const UiFbText('Name')` is the plain case; `UiFbText.localized({...})` the map.
- Every user-facing text in the schema (labels, titles, descriptions, help, placeholders, captions, option labels,
  validator and required messages, static text, repeat labels, settings button labels) is `UiFbText` / `UiFbText?`.
  Read one with `fbText(text, locale, defaultLocale)`, write one with `fbSetText(...)` (returns a new `UiFbText`;
  texts are never edited in place). The helpers in `engine/localize.dart` are the web `localize.ts` one to one:
  `fbText`, `fbTextIn`, `fbSetText`, `fbLocales`, `fbResolveLocale`, `fbLocaleDir`, `fbDefaultLocale`,
  `fbDefaultDir`, `fbLocaleName`, `fbBaseLocale`, `fbIsLocalized`; `UI_FB_DEFAULT_LOCALE` is `uiFbDefaultLocale`.
- Optional arguments are positional (`fbText(t, 'dv', 'en')`), like the web. The web helpers take a
  `Pick<UiFormDefinition, ...>`; the Dart ones take the whole `UiFormDefinition?`.
- `fbLocales` returns `UiFbResolvedLocale` (code, label and dir all non-null) instead of the web's `Required<UiFbLocale>`.
- `UiFbDir` is a string-backed extension type (`UiFbDir.ltr` / `UiFbDir.rtl`), like the other schema enums.
- `UiFormSubmission` gains `locale`, `workflowId`, `serviceCode` and `fields` (`UiFbSubmissionField`); the host's
  linkage is `UiFbSubmissionLink`. `uiFbSchemaVersion` is 2.

## Form builder revisions (history and rollback)

- Port of `revisions.ts` (`engine/revisions.dart`, pure Dart, exported from `areas/form_engine.dart`) and
  `builder-revisions.ts` (`editor/builder_revisions.dart`, `UiFbRevisionPanel`, exported from `areas/form_editor.dart`).
  `rollbackDefinition` follows the web rules step for step (deep copy of the target; current `id` and `revision`;
  merged `keyHistory`; archived options and elements appended); `test/form_engine/revisions_test.dart` ports every
  case of `revisions.spec.ts`.
- `UiFbMaybeAsync<T>` is `FutureOr<T>`. `UiFbRevisionStore` is an `abstract interface class`, so apps implement it.
  `UiFbRevision` is a class with `toJson` / `fromJson` / `clone` (the web uses a plain interface); `getRevision`
  takes an `int` and `revision` is an `int` (the definition's own `revision` stays `num?`).
- `fbCreateRevision(def, previous: ..., meta: UiFbRevisionMeta(...))`: both are named parameters (the web's are
  positional `previous?, meta?`). `UiFbRevisionMeta` is a const class.
- `UiFbMemoryRevisionStore` is a `ChangeNotifier`: `all` and `revisions(formId)` are `ValueListenable`s where the
  web has signals (`all()`, `revisions(id)()`); `clear([formId])` and `listRevisions` are the same.
- The package has no storage layer (no shared_preferences, no localStorage), so the web's `storageKey` option
  becomes a `load` / `save` pair: `load` returns the JSON text `save` last got (or null), both may throw (then the
  history stays in memory), e.g. `UiFbMemoryRevisionStore(load: () => prefs.getString('rev'), save: (j) => prefs.setString('rev', j))`.
- A missing revision throws `UiFbRevisionError` (the web throws `Error`); the panel shows any error's text.
- `UiFbRevisionPanel` shows the date with `intl` (`yMMMd` + `jm`, device locale) where the web uses `Intl.DateTimeFormat`.
  Its Restore confirmation is `showUiConfirm` (the web hosts a `ui-confirm-dialog` in the panel), same wording.
- `UiFormBuilder` gets `revisionStore` and `onRestored`; the History button opens the panel in a right drawer, and a
  restore loads the draft as one undo step, closes the drawer, shows "Loaded the earlier version as a draft" with Undo.


### Form builder schema 2: engine, renderer and lint

- `migrateDefinition`, `createDefinition`, `elementName(el, def?, locale?)`, `lintTranslations` (run inside
  `lintDefinition`, same messages), `diffDefinitions` (`textChanged`, `localesAdded`, `localesRemoved`) and
  `fbSubmissionFields(def, [locale])` are the web functions one to one, checked by the shared fixtures
  (`localize.json`, `migrate.json`, `submission-fields.json`, `engine-locale.json`, extended `definition.json`).
- `UiFormEngine` takes `locale` and `link`; `locale`, `dir`, `locales`, `defaultLocale` are plain getters (no signals),
  `setLocale` re-words everything and notifies the listeners, `setLink` only changes what later submissions carry,
  `text(t)` resolves a `UiFbText`. Async check results are stored raw (`null` passed, a String or `false` failed) and
  worded on read, so a language switch re-words them too. `UiFormSubmission.toJson()` keeps the web's key order
  (`formId, revision, locale, data, submittedAt, workflowId, serviceCode, fields`) and leaves the link keys out when unset.
- `formatValue` / `optionLabel`: the web's `locale` / `defaultLocale` arguments are named `textLocale` / `defaultLocale`
  here, because `formatValue`'s existing `locale` is the intl number and date locale.
- `UiFormRenderer` gets `locale` and `link`. Changing either keeps the engine (and the answers); a new `today` closure,
  `definition`, `data` or `mode` still restarts it (so pass a stable `today` function). The content sits in a
  `Directionality` from `fbLocaleDir`; the error summary border is `BorderDirectional`; everything else was already
  start/end based. There is no `lang` attribute to set on Flutter.
- Existing renderer tests (`test/form_renderer`) compare field labels with `fbText(field.label)` now that labels are `UiFbText`.

## Form submission to workflow (submission bridge)

- `lib/src/workflow/submission_bridge.dart` is `submission-bridge.ts` one to one (exported from the workflow area). The
  form builder folder holds nothing about it: routing, queues and approvals only live in the workflow definition.
- Dart has no structural `Pick<>` types or optional-property objects, so: `wfPickWorkflow(bindings, formId:, workflowId:,
  serviceCode:)` takes the three keys as named arguments (bindings are `UiWfSubmissionBinding`s or bare
  `UiWorkflowDefinition`s in a `List<Object>`); `wfRouteSubmission(def, s, {decisions, registry, today})` takes the web
  options as named arguments; `s` (also in `wfConditionHolds`) is a `UiFormSubmission` or a `UiWfSubmissionPayload`
  (typed `Object`). `wfSubmissionRegistry(fields, {roles, groups, channels, entity, entityLabel})` likewise.
- `UiWfSubmissionPayload` is a class with `toJson()` (plain JSON, no files, link keys left out when unset); the web
  returns a plain object. `UiWfRoute`/`UiWfRouteStep`/`UiWfRouteDecision` are classes; `result` stays a string
  (`completed` / `failed`).
- Breaking rename (0.84.1): the submission's answers field `data` is now `values` (`UiFormSubmission.values`,
  `UiWfSubmissionPayload.values`, and the `values` key in both `toJson()`s), so it no longer reads like the renderer's
  `data` (saved answers to load). No alias. Workflow refs (`trigger.data.<path>`, `input.<path>`) are unchanged.
- Breaking rename (0.84.2): a form's answers are `values` everywhere in the form builder. `UiFormRenderer(data:)` is
  `values:`; `UiFormEngine(data:)`, `UiFormEngine.fromJson(data:)` and the `data` getter are `values`; `dataPath` is
  `valuePath`; `UiFbFieldProps.excludeFromData` is `excludeFromValues` (JSON `props.excludeFromValues`, and
  `migrateDefinition` upgrades a stored `excludeFromData` on every field, nested groups included, dropping the old key);
  `wfFormAnswers` returns `(values:, error:)`. The engine's private answers map `_values` became `_answers`. No aliases.
  Not renamed: drag payloads, HTTP response `data` in option sources, other widgets' `data`, and the workflow wire names
  (`trigger.data.<path>`, `input.<path>`, the task `decide` payload's `data`). Shared fixtures: the answers key `data`
  inside engine `expect` blocks is `values`; a case's own saved-answers input stays `data`/`dataFile` in the runner.
- `wfStartFromSubmission(api, wf, s)` takes the whole `UiWorkflowApi` (no `Pick<>`; a test fake extends it) and throws a
  `StateError` synchronously when files are picked, like the web throws before returning the promise.
- `wfFormFields(form, [locale])` reads a localized label (a string or a locale map in the form JSON) with `fbText`, in
  `locale`, else the form's default language (`defaultLocale`, else the first supported locale, else `en`).
- Showcase: `form-workflow` page (Flagship group, after Workflow components). It adds a language switcher for
  the form (`UiSegmented` over `fbLocales`, driving the renderer's `locale`), which the web page does not have.

## Form builder editor: languages (multilingual editing)

- Port of the web builder's multilingual editing. `UiFormBuilderController` gets the web store's language API under the
  same names as getters (`locales`, `defaultLocale`, `multilingual`, `editLocale`, `editDir`, `defaultDir`, `translating`)
  and methods (`setEditLocale`, `text`, `defaultText`, `shown`, `setText`, `addLocale`, `removeLocale`, `setDefaultLocale`,
  `setLocaleDir`, `replace`). `addLocale(code, {label, dir})` takes its optional parts as named arguments.
  `setTextOpt(current, value)` is an extra: `setText` that gives null for an empty optional text (the web's `|| undefined`).
- `removeLocale` strips the code from the definition's JSON (any map of strings that has the code as a key, except
  `supportedLocales`), then runs `migrateDefinition`, so it is one undoable commit. `replace(raw)` migrates, keeps the
  host's `revision`, and is one undo step.
- The key of a question, section or option follows the default-language text only (never while `translating`).
- Inputs read `store.text(t)` and write `store.setText(...)` with `dir` set from the edit language; `FbSetting(trans: ...)`
  adds the default-language hint (`FbTransHint`, the web `ui-fb-trans`) under the input. Option labels, the required
  message and a check's message show the default text as placeholder instead, like the web.
- `UiFbBuilderScope.maybeOf` lets `UiFbSettingsFields` work outside a builder (global settings): there it reads and writes plain text.
- The canvas wraps the page in a `Directionality` of the edit language; its mock boxes and the section edge use
  directional alignment and borders.
- Toolbar: a compact "Languages" button with one language; with more, a `UiSegmented` language switcher and an icon-only
  button. The dialog is `showUiModal` with `UiFbLanguages` (not exported, as on the web). Preview has its own language
  switcher (only with more than one language) that starts at, and resets to, the edit language when that changes.
- Goldens `builder_phone*.png` and `builder_tablet.png` were regenerated: the toolbar has the Languages button.

## Form builder: the renderer's own words (`UiFbStrings`)

The web's `form-strings.ts` is ported to `engine/form_strings.dart`; the 88 phrases, the English table and the Dhivehi
table are generated from `fixtures/form-strings.json` (so they are byte-identical to the web's) and checked against it in
`shared_fixtures_test.dart`.

- `UiFbStrings` is a `const` class with one `String` field per key (same names as the web), `toMap()`, `merge(map)`,
  `[key]` and value equality. The tables are `uiFbStringsEn`, `uiFbStringsDv` and `uiFbStrings` (`{'en': …, 'dv': …}`).
- Override shape: `typedef UiFbStringOverrides = Map<String, Map<String, String>>` (language code, then key name). The web's
  `Partial<Record<string, Partial<UiFbStrings>>>` has no Dart twin; a map keeps the keys identical to the web and lets the
  same JSON fixture drive both. An unknown key is ignored (the web would copy it onto the object and never read it).
  `fbStrings(locale, [overrides])`, `mergeFbStringOverrides` and `fbFormat` behave exactly like the web functions
  (`fbFormat` leaves a placeholder alone only for a null value).
- Engine: `UiFormEngine(strings:)`, `engine.strings` (a getter, cached per language and overrides) and
  `engine.setStrings(overrides)`, which re-words messages and notifies listeners. `requiredMessage`, `describeDateParam`,
  `comparisonWords`, `formatValue` and `optionLabel` take the strings as an optional last (named, for the two formatters)
  parameter that defaults to English.
- `UiFbValidatorDef.defaultMessage` is `Object?` (a `String`, or a `Map<String, String>` by language code); built-ins leave
  it out. `validatorMessage(def, strings, [locale])` resolves it; `validatorMessageFor(type, defaultMessage, strings, [locale])`
  is the same from the two parts. The checks editor's preview stays English (the builder's own screens are English).
- App-wide wording: `UiFormStringsScope(strings:, child:)`, an `InheritedWidget` (the web's `provideUiFormStrings`). The renderer
  merges the scope with its own `strings` parameter per key (parameter wins) and passes the result to the engine; it follows
  changes of either with `setStrings`, so answers survive.
- `UiFbSourcePicker.placeholder` is now nullable (`null` = the strings' "Search…") and takes `strings`.
- File drop area: the web passes `fileUploadLabel` / `fileUploadHint` ("Click to upload" / "or drag & drop") to its
  `ui-file-upload`. `UiFileUpload` here already says "Tap to upload" on touch screens (`UiStrings`), so the renderer only
  passes the form words when they differ from the English table (another language or an override); English output is unchanged.
- Words the web table does not have and Flutter still writes in English: the "n of max" count of a repeat, the change list's
  "Changes / was / now", "Chosen files", and the "isn't a file type this question takes" rejection note.

## Workflow: departments, portals and queues; separation of duties; paused time limits; public processing time

Spec v1 stays at 1; every new key is optional and a definition that uses none of them serialises as before (the editors
remove a key instead of writing `null`, `{}` or `[]`). The contract is `WF-ADDU-CONTRACT.md`.

- Assignees: `UiWfAssignee.department` / `portal` / `queue` and the registry lists `departments`, `portals`, `queues`
  (`UiWfLabelled`). `WfAssigneesEditor` offers "A department › label" etc. after groups, only for the lists the registry
  has; `describeAssignees` (chips, canvas cards, permissions) reads the label and falls back to the key. `UiWfUser` is not
  extended: nothing in the UI reads a person's departments.
- Separation of duties: `UiWfApprovalStep.makerChecker` (`UiWfMakerChecker`). The approval editor's section writes the
  object and removes the key when all three are off. The role select is the library's `WfSelect` with an "Any role" empty
  option (the web select is "clearable"; the Flutter select has no clear button, so the empty option does it).
  `segregationOfDuties` errors show the server message through the existing `wfErrorText` (no new code).
- Time limit pause: `UiWfSla.pauseOnStatus` / `pauseOnEvent` / `resumeOnEvent`. There is no multi-select control in the
  library, so the three lists use `WfChecks` (a wrap of checkboxes, as the Switch step's "Values" does) under an
  `FbSetting` label. A key the list holds but the app no longer offers stays listed as "<key> (not available)" so it is never
  dropped unseen. The signal lists are hidden when the registry has no signals (unless the list already holds keys).
  `removeState` also removes the state from other states' `pauseOnStatus` (the web store's cleaning does the same).
- Public processing time: `UiWorkflowDefinition.publicProcessingTime` (`UiWfPublicProcessingTime`) in the workflow
  settings, 200 characters enforced with a `LengthLimitingTextInputFormatter` (`UiInput` has no `maxLength`). The key is
  removed when the estimate is blank and the switch is off. `UiWfRecord.publicProcessingTime` is the optional string of the
  record view; the panel (all layouts) says "Usual processing time: <estimate>" under the state when it is set.
- Audit: `lifecycle.slaPaused` "Time limit paused" and `lifecycle.slaResumed` "Time limit running again"; the history
  sentence adds the state ("Time limit paused in In review").
- No client-side lint mirrors: the builder checks nothing comparable (`unknownGroup`, `unknownRole`) itself; the engine's
  problems arrive through `api.validate`.

## 0.86.0: UiSidebarAccount

- `UiSidebarAccount` (`lib/src/layout/sidebar_account.dart`, exported with the layout area) is the twin of
  `ui-sidebar-account`: the same inputs, with `src` as `image` (an `ImageProvider`, like `UiAvatar`) and `(activate)` as
  `onPressed` (null also disables it, as on `UiButton`; `disabled` is kept for the same API).
- Menu trigger: the web `ui-menu` finds the account's inner `<button>` and sets `aria-haspopup` / `aria-expanded` on it.
  Flutter's `UiMenu` hands the trigger `toggle` and `open` through its builder, so the widget takes `expanded`, sets the
  semantics `expanded` state from it and tints itself with `selected` while it is true (the web tints on
  `aria-expanded="true"`). `UiMenu` gets no `block` option: a Flutter trigger already takes the width its parent gives it,
  which is all the web `block` does.
- Semantics: one merged button node labelled "name, subtitle, badge" (child text excluded, so it is not read twice), the
  hint as the semantic hint (the web `aria-describedby`). Collapsed, the label is also the `UiTooltip` message
  (`position: right`, which flips when there is no room, as on the web).
- Height: at least `sizeTouch` (44), and 48 on touch platforms (the web uses `--ui-size-touch`); the subtitle and hint are
  12px muted, the name `fontSizeSm` semibold, one line each with an ellipsis.
- `UiSidebarLayout` has no rail mode on either side, so `collapsed` is set by the app on both.

## 0.87.0: workflow anchors, workflow error text, form prefill and server errors

- Tour revealers: `UiTour.registerRevealer(prefix, bool Function(String id) reveal)` returns the remover (the web
  `UiTourAnchors.registerRevealer`) and `UiTour.reveal(id)` asks every revealer whose prefix the id starts with. Flutter's
  anchor registry is the static map in `tour.dart`, so the revealers live beside it. `UiTour.start` stays synchronous when
  nothing needs revealing (existing callers and tests see no change); otherwise it marks the tour active, waits for the
  revealed anchors frame by frame (a post-frame check with `scheduleFrame`, cut off by a 1 s `Timer`, so fake time in tests
  ends it), then filters the steps as before. A newer start or `stop()` during the wait wins (a start counter): the waiting
  start completes `closed`. `stop()` now also clears `active`.
- `UiWorkflowPanel.anchorPrefix`: anchors are wrapped by the internal `wfAnchor(prefix, name, child)` (no wrapper without a
  prefix). The rail (`.open`) lives in the panel's `OverlayPortal`. The web reveal opens its `ui-drawer` non-modal; here the
  drawer layouts already have a non-modal peek (`UiDrawerPeek`, used by hover), so the revealer opens the peek with a
  `_pinned` flag that keeps `_hoverOut` from closing it (the tour's scrim covering the drawer is exactly a pointer leaving).
  Closing in any way (the peek's close, a tap on the rail, the host's `open: false`) drops the pin. `.confirm` and `.task.*`
  are never revealed (dialogs), nor `.open` (on screen already), as on the web.
- `UiWorkflowTasksDrawer.anchorPrefix`: its drawer is a modal route; the revealer calls `show()` for `.task-entry` and
  `.stopped`. The route is pushed before the tour's overlay entry is inserted, so the tour stays on top.
- `showWfDecideDialog(anchorPrefix:)`, `WfRecordActions.anchorPrefix` and `WfTaskInbox.anchorPrefix` (internal) carry the
  prefix to the outcome buttons, moves, manual starts, reset, confirmation button and task rows.
- Error text: the new code is `unreachable` (not `unavailable`: an engine may itself answer `{code: 'unavailable'}` and
  its message must still show). `UiWfApiError` gets a fifth optional positional `detail` (the web constructor's order).
  `UiWorkflowHttpApi` catches anything `client.send` throws (status 0, `"<METHOD> <path>: no answer - <error>"`) and
  classifies with the public `wfIsUnavailable(status, json)`; HTML is stripped (script/style blocks, tags, whitespace) and cut
  to 300 characters with an ellipsis. `exportAudit`: 403 keeps its message, any other failure is `unreachable`. The English
  sentence is the exported `wfUnavailableMessage`.
- `wfErrorText(e, fallback, [UiStrings strings = const UiStrings()])` (positional, like the web's optional third argument)
  and `wfErrorDetail(e)` are now exported. Widgets read the strings through the internal `wfErrorTextFor(state, e, fallback)`
  (the library's strings while the state is mounted, English after), which also keeps `use_build_context_synchronously` quiet
  in the async catch blocks. The permissions page used to show only `e.message`; it now uses `wfErrorText` like the rest.
- The disclosure is the internal `WfErrorNote(text, detail:, trailing:, style:)`: a `WfNote` with a small `UiInteractive`
  toggle (chevron, `strings.technicalDetails`, 11.5px muted, `expanded` semantics) and the detail in `uiText.code` at 11px
  when open; a new detail closes it again. Used for load errors in the panel (also the stale "may be out of date" note), task
  inbox, run view, audit log (also its verify/export errors) and permissions. Action errors keep `WfNote` with the friendly text.
- Engine: `UiFormEngine(prefill:)` / `fromJson(prefill:)`, `setServerErrors(Map<String, Object>?)` returning
  `List<UiFbServerErrorItem>` (with `toJson()` and value equality) and the `serverUnmatched` getter. Server messages are merged
  into the evaluated states in `_current` (after `_evaluate`), so every reader (`pageErrors`, `submit`, `instanceState`) sees
  them. The shared fixtures `engine-prefill.json` and `engine-server.json` are byte copies of the web ones; the runner reads
  the case-level `prefill`, the `serverErrors` step with its `unmatched`, and the `serverUnmatched` expectation.
- Renderer: `prefill` restarts the engine on identity change (like `values`); `serverErrors` is applied on identity change
  and after every restart (applied before the engine listener is added, so nothing calls `setState` during `initState`).
  `onServerErrorsUnmatched` is called after the frame and focus moves to the summary (or the first field with an error when
  the form has no summary) through the existing `_showSummary`. The summary lists unmatched messages first as plain rows (a
  bullet and danger text, no link) and counts both in its heading.
- New `UiStrings` keys `workflowUnavailable` and `technicalDetails` (en + dv, the texts of the spec).

## 0.87.0: table row activation, link buttons and UiLinkScope, current page, UiSkipLink, UiDateTimePicker

- **UiLinkScope** (`lib/src/core/link_scope.dart`, exported from the root) is the web `UI_LINK_NAVIGATOR`: an
  `InheritedWidget` with `navigate(href)`, optional `isCurrent(href)` and `maybeOf(context)`. Flutter has no browser to fall
  back on, so every href is handed over (external ones too; the app opens them) and there is no internal-href or modifier
  check. Rebuild the scope when the route changes so links re-ask `isCurrent`. `@zouriel/ui/router` is Angular only.
- **Links through the scope**: `UiLink` with no `onTap`, and `UiButton` / `UiIconButton` with `href` and no `onPressed`, call
  `navigate(href)`; `onTap` / `onPressed` win. An href makes them enabled even without a scope (a tap then does nothing),
  like a web `<a href>` that is always live. `UiInteractive` gained `link` / `linkUrl` for this; a button with an href is
  announced as a link (not a button). There is no `target` (no tabs) and no `disabled`: pass `href: null` to disable one.
  `UiBreadcrumbs`, `UiFeatureCard` and `UiSideNav` items have no `href` in Flutter (callbacks only), so they are unchanged.
- **Current page**: `current: bool?` on `UiLink`, `UiButton` and `UiIconButton` (null asks `isCurrent`; never for an
  external `UiLink`), as `selected` semantics (Flutter has no aria-current). Looks as the web: link text colour, w600,
  solid 2px underline; buttons w600; ghost/outline (and icon-button link) the `selected` fill with primary text; the link
  variant the text colour and a 2px underline. Ghost/outline icons keep the theme icon colour, as on the web.
- **Table**: Flutter's `Table` has no row widget, so the row is not literally one `UiInteractive`: the first data cell is a
  `UiInteractive` (focus stop, Enter/Space, focus ring round its content, button semantics named `rowLabel` or its text,
  48dp tall on touch), and the other cells (not the selection box or the row actions) open the row through gesture
  detectors, so inner buttons win the gesture arena and keep their own taps. Rows show the hover fill and a click cursor,
  and the first cell's text is underlined while the row is hovered (the web `tr:hover .row-open`). No text-selection check:
  table text isn't selectable in Flutter.
- **UiSkipLink(target: FocusNode, label)**: a zero-size `UiInteractive` (no touch padding) whose pill shows in an
  `OverlayPortal` (the nearest `Overlay`) at top-start, below the safe area, while it has focus. Activating requests focus
  on `target` and `Scrollable.ensureVisible`s it. The visible pill also takes a tap.
- **UiDateTimePicker** (`lib/src/datepicker/date_time_picker.dart`): a `UiDatePicker` and a 136px `UiTimePicker` in a
  `LayoutBuilder` (stacked at 320px or less, the web container query) inside a container `Semantics` (no group role in
  Flutter). The parts' names use the pickers' existing `label` (the web's new `ariaLabel`). A time picked before a date is
  kept until a date comes; neither Flutter picker can be cleared, so "clearing the time" has no trigger here.
- Strings: `skipToContent`, `dateLabel`, `timeLabel` (en + dv).

## 0.88.1: blob toast shadow not clipped in the host

- `_AnimatedToast` (`toast.dart`) collapsed the gap with a `SizeTransition`, which always clips to the toast's box. The
  blob's shadow is painted by `_BlobPainter` outside that box, so on a light page it was cut off in a faint rectangle
  (a card fills its box, which hid it). The size transition is now written out (`AnimatedBuilder` + `ClipRect` +
  `Align(heightFactor)`) and clips a blob toast only while it leaves; card toasts still clip as before. The web is not
  affected: nothing above `ui-blob-toast` clips (no `overflow` on `.host`, the host element or `.blob`), and its leave
  is a scale-out with no height collapse. Test: `blob_toast_test.dart` reads the pixels around a hosted blob toast.

## 0.88.0: blob toast, toast update and promise

- **Shape** (`lib/src/dialog/blob_shape.dart`, the web `blob-shape.ts`): `uiBlobPieces(UiBlobGeometry)` returns the same
  pieces from the same numbers as the web (pill, card, the two halves of the neck, the concave joins) and `uiBlobPath`
  adds them to one `Path`, all clockwise. The web writes SVG path data; the tests on both sides assert the pieces.
- **UiBlobToast** (`blob_toast.dart`, the web `ui-blob-toast`): a `CustomPaint` of the path (shadow from `shadow2`, drawn
  with the path, as the web's `drop-shadow`), the card content in a `ClipPath` of the same path, and the pill on top.
  Progress is an unbounded `AnimationController` run by a `SpringSimulation` with the web's numbers (stiffness 260,
  damping 24); closing stops at 0 instead of bouncing, as the web's hand-stepped spring does. The pill and card are
  measured after layout (`_Measure`), the web's ResizeObserver. The 360 ms and 180 ms waits are animation
  controllers, not timers, so `pumpAndSettle` sees them. The blur in mid-transition is a `MaskFilter` on the shape and
  an `ImageFiltered` on the card content.
- **Tone colour**: `uiBlobTone(tone, page)` does in Dart what the web does with
  `oklch(from color-mix(in oklab, tone 20%, grey at the page's lightness) l calc(c * 5) h)`: the tone's hue and chroma at
  a lightness 80% of the way to the page's. The Flutter test checks 4.5:1 on the surface and on the action tint in
  every theme; the web has no per-theme colour test for it, so change the two together.
- **Pill tap**: a `GestureDetector` left out of semantics (a 38dp pill is under the 48dp target); the host's swipe and
  its dismiss action are the accessible ways out. The web pill is a button with a "Dismiss" title.
- **API differences**: `update(id, {...})` takes named values plus `clearTitle` / `clearAction` / `clearContent` (the
  web passes `undefined` in a patch object). `promise` takes `UiToastState`s, with `success` and `error` always
  functions (no string-or-object union in Dart). `content` is a `Widget` (the web takes a `TemplateRef`), and reads the
  tone with `UiBlobToast.toneOf(context)` (the web `--ui-toast-tone`). `show`'s `duration` is now nullable: 4 s, or
  zero while `loading`.
- **blobExpand** (`UiToastHost.blobExpand`, `UiBlobToast.expanded`): as the web. Hover is two `MouseRegion`s: entering
  the pill opens, leaving the whole box closes (the web makes the box hold the pointer while open, `.blob.live`), so the
  card that grows under the pointer keeps it. No focus trigger (the web opens on `focusin`; here the card is out of
  the focus order while closed and the pill is not focusable). A tap on a closed pill opens it and holds it open until
  the toast changes; the next tap dismisses.
- **Entry and exit**: a blob toast scales in and out in the host (the web `ui-scale-enter` / `-leave`); card toasts
  still slide. No `role="alert"` split, as for the card toast: one live region.

## 0.90.0: speed dial entry point (Angular only)

Angular moved `UiSpeedDial` from `@zouriel/ui/button` to its own `@zouriel/ui/speed-dial` entry point so apps that
import buttons don't ship it on first load. Dart has no entry points and tree-shakes unused widgets, so the Flutter
side has no code change; the version is bumped to keep both libraries on the same number.

## 0.100.0: choice grid `align` and tile tones

- `UiChoiceGrid.align` (`UiChoiceAlign.start` / `.center`, web `align: 'start' | 'center'`) centres a compact tile's
  label and description across and down; tiles with a `tileBuilder` stay centred as before.
- `UiChoice.tone` (`UiChoiceTone.primary/success/info/warning/danger/neutral`, web `tone`): a 5% wash of the tone over
  the surface and a 50% tone edge at rest, 8% / 80% on hover; chosen, the tone's border, its subtle fill and a 14px tick
  badge (the tone with its `*Contrast` ink; neutral is `textMuted` with `surface` ink) in the top-end corner. Toned
  tiles pad 16 x 12 so the badge never sits on the words, and their description leans 25% toward `text` so it holds
  4.5:1 on every wash (the web style contract and `grid_test.dart` check every theme).
- The web doubles the chosen edge with a 1px inset ring; Flutter has no inset shadow, so it draws a 2px border and
  gives the extra pixel back from the padding (nothing shifts). The subtle fill is `uiMix(tone, 0.1, surface)`, the
  web's default `--ui-color-<tone>-subtle`; Flutter has no per-theme subtle tokens (only the Addu theme overrides them
  on the web).
- The tile label now wraps instead of truncating to one line, as it always did on the web (needed for "Very
  dissatisfied" in a narrow tile).

## 0.108.1: liquid glass refraction only at the rim

- `shaders/liquid_glass.frag` computed the distance to the card edge without the interior term of the
  rounded-box distance (`min(max(q.x, q.y), 0)`), so inside the straight part of a card the distance stayed
  at the corner radius. With the 24px refraction band wider than the radius, the whole interior was displaced
  radially (a slight lens over the card's content). Now only the rim band bends the backdrop, as on the web.
  Flutter-only: the Angular twin refracts with an SVG displacement map that has no such term.

## 0.108.0: card glass strengths and transparent app background

- `UiCard.glassStrength` (`UiCardGlassStrength.frosted`, `.clear`, `.liquid`) mirrors Angular `glassStrength`.
  Frosted keeps the original blur and AA-preserving tint. Clear applies the card's 24px blur, saturation and
  per-theme floor/ceiling squeeze. Liquid uses a maximum 20% surface tint, light blur, saturation, a specular
  rim, sheen and a page-colour text halo; a runtime fragment shader in `ImageFilter.shader` bends the backdrop
  at the rounded edge when supported, and the same surface falls back to blur/saturation/rim/sheen when it is not.
  High contrast maps reduced transparency to frosted for liquid and solid surface for clear, matching the web's
  reduced-transparency/contrast rules. The Angular twin already shipped this API, so the release is Flutter-only.
- `UiApp.background` overrides the root and page-route `ColoredBox` colour. Null keeps the theme `bg` token;
  `Color(0x00000000)` leaves a host window or wallpaper visible. This is Flutter-only because the web app's
  page background is CSS-owned.

## Drag onto target (`UiDragItem<T>`, `UiDropTarget<T>`)

- Named `UiDragItem` (`[uiDragItem]` on Angular, `UiDragItem<T>` on Flutter) + `UiDropTarget` (`[uiDropTarget]` on
  Angular, `UiDropTarget<T>` on Flutter) rather than `UiDraggable`, because `UiDraggable` already exists in
  `@zouriel/ui/window` and `package:zouriel_ui/zouriel_ui.dart` for free-position window dragging.
- `UiDragCoordinator` is scoped per root `OverlayState` via an `Expando`, so apps and tests need no wrapper widget.
- Touch uses `LongPressGestureRecognizer` (`uiLongPressDuration` = 500 ms, matching `UI_LONG_PRESS_MS`) with
  `MediaQuery.maybeGestureSettingsOf(context)` so swiping a `Scrollable` scrolls cleanly; mouse/trackpad/stylus uses
  `PanGestureRecognizer` so desktop drags start immediately after a small movement.
- Auto-scroll uses `EdgeDraggingAutoScroller` on the nearest `Scrollable`; Escape cancels via `HardwareKeyboard`;
  announcements use `SemanticsService.sendAnnouncement`. Reduced motion (`!context.uiAnimate`) skips the ghost lift
  scale animation.

## UiContactChannels SMS row (0.114.0)

- `sms`, `smsStatus`, `smsTickLabel`, `smsError`, `smsBusy`, `smsLabel`, `smsValue`, `onSmsSend`, `onSmsRetry` =
  the web's `[sms]` … `(smsRetry)`. `UiSendStatus` is the shared enum; `UiEmailStatus` stays as a `typedef`, so
  `UiEmailStatus.sent` and existing switches keep compiling (the web keeps `UiEmailStatus` as a type alias too).
- The email and SMS status cells are one builder fed a private `_Send` record. The email keeps its old keys
  (`ui-contact-status`, `-sent`, `-send`, `-retry`, `-busy`, `-error`); the SMS's are `ui-contact-sms-*`, its value
  `ui-contact-sms-value`.
- Columns: the web's `.apps` block is 4 + 28 = 32px tall and the next grid row starts 8px under it, while Flutter's
  messenger row lays out at the full 44px hit height (so nothing changes for cards without SMS). When the SMS row
  follows, the messenger row becomes a `_SlopBox` 32 tall with its 44px child placed at -4 (`childTop`), so the
  SMS row starts 8 under the boxes as on the web and the hit areas still reach 8 above and below the boxes
  (`_SlopBox` takes hits over its whole child, and those bands stay inside the column).

## UiContactChannels disabled SMS row (0.115.0)

- `smsDisabled`, `smsDisabledReason` = the web's `[smsDisabled]`, `[smsDisabledReason]`. They ride on the private
  `_Send` record (`disabled`, `reason`), so the email row is untouched; `shownError` is empty while disabled.
- No `aria-describedby` in Flutter: the row is a `Semantics(container: true, enabled: false, hint: reason)` keyed
  `ui-contact-sms-row`, and the reason text (`ui-contact-sms-reason`) is wrapped in `ExcludeSemantics` so it is read
  once, as the hint. The web's group carries `aria-label="SMS"`: in columns the container takes "SMS" from the label
  text (the value's `UiTooltip` is its own node); in compact it gets `label: smsLabel ?? contactSms` explicitly.
- The status cell keeps its 44 minimum width in columns (an empty `SizedBox.shrink()` inside the `ConstrainedBox`),
  so the row sits where a ticked row sits. An enabled Send row in columns is taller than 32 (the small button's 48
  touch target), as before; the disabled row matches the 32-tall ticked row, which is the web's row height.
- `onSmsSend` / `onSmsRetry` are passed as null while disabled, on top of the buttons not being built.

## UiScrollStory (0.131.0)

- The version jumps from 0.116.0 to match the web; the web's 0.117 to 0.130 theme and site work is still owed here.
- `position: sticky` has no counterpart in a box layout, so the words take their own height in a `Column` and the
  visual lies over them in a `Flow` that repaints with the scroll position: no rebuild on scroll, and taps land where
  it is drawn. When narrow the column keeps an empty box of the visual's height after the lead.
- CSS variables are parameters: `pinTop`, `visualFraction` (.56), `breakpoint` (960). The view is the scroll view's own
  height, so there is no `--ui-scroll-story-view`.
- The web marks the step being read with `data-active`; here `onStepChanged` says which it is.

## Canvas editor pieces (0.132.0)

- `UiFloatingToolbar`, `UiToolRail` are the web's `ui-floating-toolbar`, `ui-tool-rail`. A toolbar's content is a list of
  `UiToolbarItem(label, child, group, keepOpen)` instead of `[uiToolbarItem]` children. `uiPlaceToolbar` is the shared
  placement, tested with the web's numbers. Both, and `UiFloatingPanel`, go in the host's `Stack`.
- One Tab stop per bar: `UiRovingGroup` is a traversal policy, since there is no `tabindex`. A field or slider in the bar
  keeps the arrows.
- A finger's target is 48 here (44 on the web), so a bar or rail is a little longer on a phone.
- `UiTransformBox` and `UiPathEditor`: handles keep their size through `scale`, as on the web. Flutter only hit-tests inside
  a parent's bounds, so put them in the stage's own `Stack` (box moved by the pan) rather than inside the zoomed design;
  the showcase's Editor demo does.
- The web's cursor sheet and its animated `ui-snap-guides` avoid page-wide style and layout work that Flutter doesn't have.
- `UiTooltipSide` is the web's `UI_TOOLTIP_POSITION`; `show: false` keeps tooltips shut where names are written out.
- `UiSequencer`: `thumbnails` are `ImageProvider`s, `onRowToggle` the web's `(rowToggle)`. The arrow on a bar is 48 wide.
- `UiChoiceGrid.draggable` is the web's `dragType`: a `LongPressDraggable` carrying the `UiChoice`, as `UiImagePicker` has.
- `ui-search-input` suggestions (0.118 on the web), and so the 0.132 fix for answers that arrive late, are still owed here.

**Chat widget over an app's bars (web 0.133).** `insets` (`UiChatInsets`), `size` (`UiChatLauncherSize`), `busy` /
`busyLabel`, Escape only while the panel is open and focus is inside, and a log that stays at its end when its height
changes (`ScrollPhysics`, the web's "pinned" within 48px). Where Flutter differs:

- `md` is 64 at every width: Flutter never had the web's 52px phone bubble, nor its assistance-bar lift.
- The draggable panel still opens beside the head (the web stacks it above or below when it can), moved as needed to stay
  between the insets.
- The drag-to-dismiss target rises with `insets.bottom`, so it stays reachable above a sheet.
- The log follows new messages like the web (within 48px of the end). It is done in the log's `ScrollPosition`: a
  `ScrollPhysics` is handed stale "old" metrics after a correction in a `SingleChildScrollView`.

**Chat widget: avatar closes, `closeOnBack`.** Tapping the header avatar closes the panel (pointer only). `closeOnBack`
(default false) makes the system back close an open panel, through `PopScope`, so the widget must be inside a route and
have `onOpenChanged`. Another blocking `PopScope` on the same page is told of the same back press too.

**Chat widget: message preview (0.135).** `preview`, `previewId`, `previewDuration` (a `Duration`; the web takes ms),
`previewCloseLabel` and `onPreviewClosed` (web `(previewClosed)`) with `UiChatPreviewCloseReason`. Where Flutter differs:

- The bubble's text is itself the live region; the web keeps a hidden `role="status"` outside it. During a drag it stays in
  the semantics tree, drawn transparent, so it isn't announced again.
- The clock runs in 100ms steps like the toasts', and pauses on hover, focus and drag; let go, it stays at least a second.
- The hover pill now shows the `unread` badge too, as on the web.

**Photo card (0.140).** `UiPhotoCard` is the web's `ui-photo-card`, with every size (including the new `wide`) and both
layouts. Where Flutter differs:

- `image` is the web's `src`, `position` (a `UiRepositionPosition`) its `focal`/`position`, `child` its projected content.
- `onTap` is the web's `href` and `(activate)`; null makes it a plain picture, and `link: true` announces a link.
- The pressed state is `UiInteractive`'s usual shrink at every size; the web shrinks only `wide`.

**Photo grid (0.143).** `UiPhotoGrid` is the web's `ui-photo-grid`, all four variants, the same widths and gaps. Where
Flutter differs:

- `itemWidth` is a `UiPhotoGridItemWidth` (`.percent(44)`, `.px(160)`), the web's `"44%"` or `"160px"`.
- `gutter` (default 20) is the web's `--ui-page-gutter`: pass the page's side padding. The row is drawn into it, but a
  touch that starts in the padding itself doesn't reach the row, since Flutter only hit-tests inside a widget's box.
- Every child is wrapped as a list item; the web asks for `role="listitem"` on children other than its own cards.
- A card made taller by its row keeps its kicker at the top, and stacked link lines meet at the bottom, as on the web.

`UiListItem.hintWrap` (already on the web) was missing and is now ported. `UiAvatarTag.showPrefix` is new on both sides.

**Bottom nav: actions and floating (0.142).** `UiBottomNavItem.actions` (`UiBottomNavAction`), `onAction` (the web's
`(action)`, a `UiBottomNavActionEvent` with `item` and `action`) and `floating`. `uiBlobRise` is the web's, checked with the
same numbers. Where Flutter differs:

- The open bar and blob are drawn in the nearest `Overlay`, over the page: a widget can't be tapped outside its parent's box,
  and anything around the bar may clip. The bar on the page stays and takes the presses, drawn with opacity 0.
- Back is an empty route on the root navigator while the blob is open, not a `PopScope`, which would also call every other
  `PopScope` on the page (an app shell that goes to its first tab on Back). It needs a `Navigator` above, as `UiApp` has.
- `floating` lays out as wide as it is given, margins included; put it at the bottom of a `Stack`. `UiBottomNav.floatingSpace`
  is the web's `UI_BOTTOM_NAV_FLOATING_SPACE`.
- The floating glass uses the CSS values as deviations (blur 10, shadow 14), so it matches the website; `glass` keeps this
  library's usual half of `--ui-glass-blur`.

**Point picker (0.148).** `UiPointPicker`, the web `ui-point-picker`. Where Flutter differs:

- `image` (an `ImageProvider`) for `src`; `disabled` is `enabled`; the two-way `points` and `active` are value plus
  `onPointsChanged` / `onActiveChanged`.
- A handle's touch target is pushed inward at the picture's edges (the dot stays on the point): a widget can't be hit
  outside its parent's box.
- A handle's recognizer wins the arena on touch-down, so no scroll view around it can take the drag.

## Artsies themes, cover cards, shelf, comment thread (0.149.0)

- The themes add four tokens: `fieldRadius` and `buttonRadius` (both equal to `radius` everywhere else) and
  the nullable `fontWeightHeading` / `lineHeightHeading`, which `UiTypography` applies to every heading.
- `tool/gen_tokens.mjs` lists the web tokens with no Flutter twin in `ANGULAR_ONLY`; take one out when
  its twin lands.
- Web `src` is `src` (an address) or `image` (an `ImageProvider`); the `[cover-action]` and
  `[thread-signed-out]` slots are `coverAction` and `signedOut`; `clear()` is on `UiCommentThreadState`.
- A card with an `href` follows it through `UiLinkScope`; `onActivate` is for a card without one.

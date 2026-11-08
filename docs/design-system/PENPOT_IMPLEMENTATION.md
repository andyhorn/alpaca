> **Archived.** The design system now lives in OpenPencil; see `OPENPENCIL_IMPLEMENTATION.md`. This file is kept for history, and the Penpot file is the old reference.

# Penpot Implementation Guide

How the Alpaca design system is built in Penpot with the Plugin API (run through the `penpot-bigmac` MCP `execute_code` tool). Every snippet here was run against a live file. The Flutter side is `shared/ui_kit`; `DESIGN_SYSTEM.md` is the specification.

## Prerequisites

1. Open the Penpot file and the Penpot MCP plugin, and connect it.
2. In Claude Code, run `/mcp` and confirm `penpot-bigmac` is connected.
3. Read the file name and page list before writing anything.
4. Upload the fonts to the team Fonts page. Check them with `penpot.fonts.findByName('Figtree')`.

The plugin API cannot rename a file (`penpot.currentFile.name` is read-only). Rename it in the Penpot UI.

## What exists

| Page | Contents |
|------|----------|
| `Design System` | Foundations (`Colors`, `Colors (Dark)`, `Typography`, `Spacing, Radius & Elevation`), the component library, the `ic_*` icon grid, and `Components (Dark)`. Section labels sit above each area. |
| `Screens` | 17 light screens (left four columns) and their 17 dark clones (right four columns), 390x844, with row and column labels. |
| `Cover` | Title board: name, brand swatches, fonts, tokens, update date. |

Token sets, all always active: `color/light` (44, names `color.*`), `color/dark` (44, names `colorDark.*`), `core` (spacing, radius, elevation, typography). There are no theme presets: light boards bind `color.*` and dark boards bind `colorDark.*`, so both can be shown at once.

## Design rules

- **Always bind tokens.** Components and screens must not carry bare hex values, pixel paddings or radii. Bind fill, stroke, radius, padding, gap, typography and shadow to tokens (see Binding).
- Fonts: Figtree for UI, Geist Mono for code (both SIL OFL 1.1, so the files can live in the repo). Figtree also has a 600 weight, but the app registers only 400, 500 and 700: headings and `titleLarge` use 700, titles and labels use 500, body uses 400.
- 4px grid. Spacing, radius and elevation come from the `core` set.
- Only literal left: the disabled state uses `opacity: 0.38` (no opacity token yet).

## Token value formats

- Colour: a hex string such as `#6B4F36`.
- Typography value object, all strings: `fontFamilies`, `fontSizes`, `fontWeight`, `lineHeight`, `letterSpacing`, `textCase`, `textDecoration`. When read back, `token.value` uses `fontFamily` (array) and `fontSize`, while `resolvedValue` uses `fontFamilies` and `fontSizes`.
- **`lineHeight` is a ratio, not pixels.** Store `1.5` for 16/24. A value of `24` renders text 24 times taller. Compute `lineHeightPx / fontSizePx`. Flutter uses the same ratio (`height: lineHeight / fontSize`).
- Shadow value: an array of objects with `offsetX`, `offsetY`, `blur`, `spread`, `color`, `inset` (strings and a boolean). Alpha is kept even though `resolvedValue` can show `#000000`.
- Changing a token's value does not update shapes that are already bound. See Binding.

## API gotchas

- `tokens.addTheme({ group, name })` takes one object. `penpot.createPage()` takes no name; set `page.name`.
- Theme presets are not used (they would switch sets off). Activate or deactivate sets directly with `set.toggleActive()`.
- A page is not current until you `await penpot.openPage(page)`; `penpot.root` is the current page's root.
- Create text with `penpot.createText(str)`, then `parent.appendChild(t)`, then set font properties. Apply a font with `font.applyToText(t, variant)` where `variant = font.variants.find(v => v.fontWeight === '500' && v.fontStyle === 'normal')`. Set `fontSize` as a string.
- Set a text's colour with `t.fills = [{ fillColor: '#1F1F1F', fillOpacity: 1 }]`. There is no `t.fill`, and `'transparent'` is not a colour (use `fills = []`).
- Text width: `growType = 'auto-width'` for one line. For wrapping text use `resize(w, h)`, then `growType = 'auto-height'` and `t.layoutChild.horizontalSizing = 'fill'`.
- Flex layout: `board.addFlexLayout()`, then `board.flex.dir`, `alignItems`, `justifyContent`, `rowGap`, `columnGap`, `horizontalPadding`, `verticalPadding`. A board's own sizing is `board.flex.horizontalSizing` / `verticalSizing` (`'fix' | 'auto' | 'fill'`). A child's fill sizing is `child.layoutChild.horizontalSizing`. Set `auto` after `resize()`, which resets it to fixed.
- `clipContent = false` on any board that holds shadowed children.
- A text whose `characters` you overrode on an instance can keep a stale width (for example 50 px under a 123 px label), which shifts it off-centre in a centred layout. Assign the string with a trailing space, wait, then assign it back to force a re-measure.
- Heights can read stale right after creation; `await` a short sleep or export to check.
- Shape objects are snapshots. Re-fetch with `penpotUtils.findShapeById(id)` before changing a shape after other edits.
- `export_shape` takes a shape id, not a name.
- Page-level search helpers differ from the docs: use `penpotUtils.findShapes(predicate, root)`; `penpot.currentPage.findAllShapes` does not exist.
- A reload can drop unsaved plugin changes. Re-read the file after each batch.

## Binding tokens

`shape.applyToken(token, props)` has three traps:

1. **Applying a token that is already bound removes the binding.** Only apply where `shape.tokens[prop] !== tokenName`.
2. **Do several bindings for one shape in the same tick**, then wait (about 350 ms) before the next shape. Spreading one shape's bindings across awaits can drop earlier ones, and so can using an old shape handle.
3. Re-applying after a token value change does nothing for a shape already bound to that token. Toggle it through another token first, or bind fresh.

Binding helper (idempotent):

```javascript
const sleep = ms => new Promise(r => setTimeout(r, ms));
const T = n => { const t = penpotUtils.findTokenByName(n); if (!t) throw new Error('missing token ' + n); return t; };
const ALL_CORNERS = ['borderRadiusTopLeft', 'borderRadiusTopRight', 'borderRadiusBottomRight', 'borderRadiusBottomLeft'];

// jobs: [{ id, binds: [[tokenName, [props...]], ...] }]
async function bindAll(jobs) {
  let applied = 0;
  for (const { id, binds } of jobs) {
    const s = penpotUtils.findShapeById(id);
    const bound = s.tokens || {};
    let touched = false;
    for (const [tok, props] of binds) {
      const missing = props.filter(p => bound[p] !== tok);
      if (missing.length) { s.applyToken(T(tok), missing); applied++; touched = true; }
    }
    if (touched) await sleep(350);
  }
  return applied;
}
```

Run `bindAll` until it returns `0`; each call should stay under about 25 shapes. Per-corner radius (a chat bubble tail) must bind each corner separately; an "all corners" bind plus one override fights itself.

Property names: colour `fill`, `strokeColor`; radius `borderRadiusTopLeft` and the other three corners; spacing `paddingLeft`, `paddingRight`, `paddingTop`, `paddingBottom`, `rowGap`, `columnGap`; text `typography`; elevation `shadow`.

Role map used by the existing components:

| Part | Fill | Other |
|------|------|-------|
| Primary button | `color.primary`, label `color.onPrimary` | radius `radius.sm2`, padding `spacing.xl` x `spacing.md`, label `text.labelLarge` |
| Secondary button | `color.secondaryContainer`, label `color.onSecondaryContainer` | stroke `color.border` |
| Tertiary button | none, label `color.primary` | |
| Card | `color.surface` | radius `radius.md`, padding `spacing.lg`, gap `spacing.xs`, shadow `elevation.level1` (Elevated: `level2`), title `text.titleMedium`, subtitle `text.bodySmall` in `color.textTertiary` |
| Text field | `color.surface`, stroke `color.border` | radius `radius.sm2`, padding `spacing.mdLg` x `spacing.md`, placeholder `color.textMuted` + `text.bodyMedium` |
| Search bar | `color.surfaceVariant` | radius `radius.xl`, gap `spacing.md`, placeholder `color.textTertiary` |
| User message | `color.primaryContainer`, text `color.onPrimaryContainer` | radius `radius.mdLg`, bottom-right `radius.xs`, role `text.labelSmall`, body `text.bodyMedium` |
| Assistant message | `color.surface`, stroke `color.border`, text `color.textPrimary` | bottom-left `radius.xs` |
| Screen | `color.background` | app bar and composer `color.surface`, title `text.titleLarge` |

## Building a component

1. Build a flex board with `penpot.createBoard()`, add children, set fonts as above.
2. Turn it into a component: `penpot.library.local.createComponent([board])`. The returned component's `mainInstance()` is the shape to edit. The board left on the canvas becomes a copy of the component.
3. Bind tokens on the main instance.

Library component names containing `/` are split into path segments, so `"Button / Primary / Default"` comes back as `"Default"`. Do not parse variant properties from names. Identify a variant main by its fill, opacity or the properties you passed in.

## Variants

```javascript
const container = penpotUtils.createVariantContainer([
  { shape: primaryDefaultMain,  properties: { Type: 'Primary', State: 'Default' } },
  { shape: primaryDisabledMain, properties: { Type: 'Primary', State: 'Disabled' } },
]);
container.name = 'Button';
```

Pass the `mainInstance()` shapes. If an extra property such as `Property 3` appears, remove it with `container.variants.removeProperty(2)`. Find a variant later with `container.variants.variantComponents().find(c => c.variantProps.Type === 'Primary')`. The variant components then no longer appear in `penpot.library.local.components` under their own names; find the container on the page by name and `isVariantContainer()`.

## Using components on screens

```javascript
const inst = component.instance();           // lands on the current page
parent.appendChild(inst);                    // allowed into a layout board
inst.layoutChild.horizontalSizing = 'fill';
```

- Edit text with `penpotUtils.findShapes(x => x.type === 'text' && x.name === 'Message', inst)[0]`. Filter on `type === 'text'`: the instance board can share the name.
- A component instance cannot take children (`Cannot change the structure of a component copy`). To add children, `inst.detach()` first, and rebind the card tokens on the detached board.
- Set `flex.verticalSizing = 'auto'` on an instance whose text wraps, or the container will not grow.

## Component library

All on the `Design System` page, light, bound to tokens. Icons are real Material icons; see Icons.

| Group | Components (variant properties) |
|-------|---------------------------------|
| Primitives | `ic_*` icons (29, see Icons), `Spinner` (Size 14/20/24), `Chip`, `Status line` (Reachable/Unreachable/Testing), `Banner` (Error/Info), `Empty state` |
| Controls | `Button` (Type x State), `Icon button filled` (Enabled/Disabled), `FAB` (label), `Segmented backend`, `Field` (Default/Error), `Text Field`, `Search Bar`, `Search field`, `Pull bar`, `Proxy editor`, `Chat input`, `Model selector` (Closed/Open) |
| Bars and tiles | `App bar` (Home/Detail/Refresh), `Home tile`, `Chat session card` |
| Cards | `Card` (Elevation), `Server card` (Active x Status), `Model card` (Loaded), `Discovered server card` (Ollama/Other), `Pull progress` |
| Messages | `Message` (User/Assistant/Streaming/Thinking) |
| Dialogs | `Dialog confirm delete`, `Dialog server edit`, `Dialog system prompt`, `Dialog model load` |

Screens (390x844): Home; Chat sessions (list, empty, error); Chat (conversation, empty, no models); Models (list, pulling, empty); Servers (list, discovered, empty); four dialog boards over their parent screen. The web-only proxy editor appears as a footer on Servers.

Building blocks used to make them (run in one `execute_code` call each, keep the helpers in `storage`):

- Create a board with `penpot.createBoard()` and `addFlexLayout()`, read spacing and radius numbers from the tokens (`Number(token.value)`), and queue a binding for each property.
- Bind each shape's properties in one tick (idempotent, see Binding tokens), then audit.
- A variant property whose value is a state (`Loaded: Yes`) is easiest to build as separate mains that are combined with `penpotUtils.createVariantContainer`. To add variants to an existing container later, `container.appendChild(main)`, then `variantComponent.setVariantProperty(0, 'Streaming')`.
- Resize a variant container with a fit helper after its text has settled, or text is clipped.
- A nested instance inside an instance can be switched with `inst.switchVariant(0, 'Disabled')`.
- Absolute-positioned children of a layout board (FABs, scrims): `child.layoutChild.absolute = true`, then set `x`/`y`.

## Icons

Icons are real Material icons, one 24x24 component per icon (`ic_<flutter name>` boards, 29 of them, in a grid on the `Design System` page below the component rows). The path fill is bound to a colour token; each use overrides the colour (and size) on the instance.

Source: npm `@material-design-icons/svg` 0.14.15 (Apache-2.0, the classic Material Icons set that Flutter's `Icons.*` uses). Mapping from a Flutter name:

- `Icons.x_outlined` is `outlined/x.svg`.
- Every other name, including the `_outline` ones (`delete_outline`, `error_outline`, `check_circle_outline`), is `filled/<name>.svg`.
- Exception: `info_outline` is `outlined/info.svg`.

Adding an icon:

1. Find the SVG, read the `d` attribute of each `<path>` (two icons have two paths: `psychology_outlined`, `search_off`).
2. `penpot.createShapeFromSvg('<svg ... viewBox="0 0 24 24"><path d="..."/></svg>')` returns a group of a background rectangle and the paths.
3. Create a 24x24 board named `ic_<name>` (no layout, no fill, `clipContent = false`) at the group's position, move the paths into it, remove the group, set each path's fill and `constraintsHorizontal/Vertical = 'scale'`, then `createComponent([board])`.
4. Bind the path fill to `color.textTertiary` (the default), then use the icon in components as `component.instance()` with `resize(size, size)` and a fill override on the path (`token.applyToShapes(paths, ['fill'])`).

Gotchas:

- `swapComponent` works on instances and on nested copies, but the swapped icon keeps its old scale. After swapping inside an Empty state, resize the instance to 48 and then set the path to 40x40 at a 4 px inset, or it renders at 72 px.
- A nested copy's structure cannot change, so swap icons in the main component and let copies follow.
- A swapped or replaced icon in a main component resets its colour override and the dark clones' overrides to the main's light tokens. After any icon change, rebind the dark boards (see Dark mode).
- Create all icons in one call: `createShapeFromSvg` takes about 0.1 s each.

## Dark mode

Binding resolves by token name against the active sets, so a name can only mean one colour at a time. Dark values therefore have their own names: the set `color/dark` holds the 44 dark colours as `colorDark.<name>` (for example `colorDark.primary`), always active next to `color/light`. That is the single source for dark colours, and Flutter parity (`AppDarkColors`) is checked against it. There is no theme switch; to preview a new light design in dark, build its dark board as below.

Dark boards are built by cloning a light board and rebinding every `color.X` fill and stroke to `colorDark.X`:

- Instances accept overrides, so nested component children rebind too (`shape.applyToken(token, ['fill'])` on a child of an instance).
- Keep scrims dark in both modes: bind them to `colorDark.surfaceContainerLowest` at 0.45 opacity, not `colorDark.textPrimary`.
- Rebind in bulk, not shape by shape (see Large files). Audit afterwards: no shape in a dark board may still have a `color.*` binding.

Where they are: `Colors (Dark)` and `Components (Dark)` on `Design System`, and one `... (Dark)` clone of every screen, four columns to the right of its light twin, on `Screens`.

## Large files

Once the file holds a few thousand bound shapes, every `applyToken` blocks Penpot for about 3 seconds, and `findShapeById` takes about 0.7 seconds. A loop of per-shape applies then runs for many minutes, and the plugin tab stops sending heartbeats (the MCP reports it as suspended even if the tab is in front).

- Apply one token to many shapes in a single call: `token.applyToShapes(shapes, ['fill'])`. Group the work by token and property, and keep each `execute_code` call under about 45 seconds.
- Collect shapes once (`penpotUtils.findShapes`) and reuse them; avoid `findShapeById` in loops.
- When a call is moved to the background or times out, check `storage` before re-running it; the work may have partly applied.
- Text shapes can lose a binding when fill and typography are applied separately (`applyToShapes` for fill, then typography, in separate calls). After any pass, audit that every text has both `typography` and `fill`.

## Verifying

- Export the board with `export_shape` and look at it.
- Audit that nothing escaped tokens:

```javascript
const bad = [];
for (const name of ['Design System', 'Screens']) {
  const p = penpotUtils.getPageByName(name); await penpot.openPage(p);
  for (const s of penpotUtils.findShapes(() => true, p.root)) {
    const tk = s.tokens || {};
    if (s.type === 'text' && (!tk.typography || !tk.fill)) bad.push(`${name}:${s.name}`);
    if (s.type === 'text' && Number(s.lineHeight) > 4) bad.push(`${name}:${s.name}:lineHeight=${s.lineHeight}`);
  }
}
return bad;
```

  Text inside the specimen boards (`Colors`, `Spacing, Radius & Elevation`) will show up; the audit that matters is the components and screens.
- Check Flutter separately: `cd shared/ui_kit && flutter analyze`, then the very_good_cli `test` tool (the repo blocks a bare `flutter test`).

## Flutter parity

`shared/ui_kit` mirrors the tokens: `AppColors` / `AppDarkColors`, `AppFontSizes`, `AppLineHeights`, `AppFontWeights` (regular 400, medium 500, bold 700), spacing, radius, shadows. When a token changes here, change it there. Font files are registered in `shared/ui_kit/pubspec.yaml` and referenced as `packages/ui_kit/<family>` in `AppFonts`.

## Font licensing

Figtree and Geist Mono are SIL OFL 1.1; their licence texts sit next to the font files in `shared/ui_kit/assets/fonts/`. The project moved off Satoshi (Fontshare FFL) because that licence forbids putting the files in a public repository.

Changing the UI font later: edit `fontFamily` on the `text.*` typography tokens in `core`, then toggle each bound text through another typography token and back (see Binding tokens), restyle unbound text with `font.applyToText`, and update the assets, `pubspec.yaml` and `AppFonts` in `shared/ui_kit`.

## Maintenance

1. Change tokens first, then components.
2. Use component instances, not copies.
3. Keep this file, `DESIGN_SYSTEM.md` and `shared/ui_kit` in step.
4. Record open work in `HANDOFF.md`.

*Last updated: 2026-11-07*

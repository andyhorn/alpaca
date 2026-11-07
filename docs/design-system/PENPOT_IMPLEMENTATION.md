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
| `Design System` | `Colors` (light), `Colors (Dark)`, `Typography`, `Spacing, Radius & Elevation`, and the components `Button` (Type x State), `Text Field`, `Search Bar`, `Card` (Elevation), `Message` (Role) |
| `Screens` | `Chat`, `Models`, `Servers` (390x844, built from component instances) |
| `Cover` | empty |

Token sets: `color/light` (44), `color/dark` (44), `core` (spacing, radius, elevation, typography). Themes `Mode/Light` and `Mode/Dark` each include `core`.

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
- `resolvedValue` follows the active sets. With `color/light` active, `color/dark` tokens still report their raw `value` correctly but a `resolvedValue` of the light colour. Read `value` for the real number.
- Changing a token's value does not update shapes that are already bound. See Binding.

## API gotchas

- `tokens.addTheme({ group, name })` takes one object. `penpot.createPage()` takes no name; set `page.name`.
- A theme only activates the sets it includes, so each theme includes `core`.
- A page is not current until you `await penpot.openPage(page)`; `penpot.root` is the current page's root.
- Create text with `penpot.createText(str)`, then `parent.appendChild(t)`, then set font properties. Apply a font with `font.applyToText(t, variant)` where `variant = font.variants.find(v => v.fontWeight === '500' && v.fontStyle === 'normal')`. Set `fontSize` as a string.
- Set a text's colour with `t.fills = [{ fillColor: '#1F1F1F', fillOpacity: 1 }]`. There is no `t.fill`, and `'transparent'` is not a colour (use `fills = []`).
- Text width: `growType = 'auto-width'` for one line. For wrapping text use `resize(w, h)`, then `growType = 'auto-height'` and `t.layoutChild.horizontalSizing = 'fill'`.
- Flex layout: `board.addFlexLayout()`, then `board.flex.dir`, `alignItems`, `justifyContent`, `rowGap`, `columnGap`, `horizontalPadding`, `verticalPadding`. A board's own sizing is `board.flex.horizontalSizing` / `verticalSizing` (`'fix' | 'auto' | 'fill'`). A child's fill sizing is `child.layoutChild.horizontalSizing`. Set `auto` after `resize()`, which resets it to fixed.
- `clipContent = false` on any board that holds shadowed children.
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

## Dark mode

Binding follows the active sets, so one bound board shows light or dark depending on the theme. `Colors (Dark)` is a clone of `Colors` with fixed values taken from `color/dark` `value`, so both modes can sit side by side. To check dark mode for a component, activate `Mode/Dark` and export.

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

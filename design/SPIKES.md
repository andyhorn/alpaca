# Phase 0 spikes

Each entry: PASS / FAIL / UNCONFIRMED, the API used, the workaround. Order: S2 first.
Gate G0 needs S1, S2, S4, S5, S6, S9 and headless S3.

| Spike | Status | API / finding |
|-------|--------|---------------|
| S2 Mode inheritance | **PASS** | `figma.graph.updateNode(id,{variableModes:{[collId]:modeId}})`; nested frame and a nested **instance** both resolve `Dark` and render dark (PNG checked) |
| S1 stdin round trip, 1 MB payload | **PASS** | `openpencil eval FILE --stdin` with a 1,000,047-byte script ran in 0.7 s; `-w` writes the file back |
| S3 Fonts (headless PNG) | **PASS with caveat** | Figtree 400/500/700 and Geist Mono 400 load in `eval` (source `google`, needs network) and the exported PNG shows the right glyphs (not Inter). A fresh `openpencil fonts FILE` run reports them "substituted: Inter" because nothing has loaded them in that process; judge by the PNG. App-side `get_font_status` is still WP3.4. |
| S4 Variants | **PASS with traps** | `combineAsVariants` makes `COMPONENT_SET` with props `Type`, `State` from names; `swapComponent` and `setProperties({Type:'Secondary'})` switch variants. Traps: the set is named after the first variant (rename it); a text override on an instance is **lost** on `swapComponent`, so use TEXT component properties |
| S5 Layout, sizing, bindings | **PASS** | `layoutMode`, `itemSpacing`, `paddingLeft/Right/Top/Bottom`, `primaryAxisAlignItems`, `counterAxisAlignItems`, `layoutSizingHorizontal/Vertical` = `FIXED|HUG|FILL`, `layoutPositioning='ABSOLUTE'`; per-corner `topLeftRadius`... settable (`cornerRadius` then reads null); `figma.bindVariable` accepts `itemSpacing`, `paddingLeft`, `cornerRadius`, `topLeftRadius`, `width`, `fontSize`, `letterSpacing`, `lineHeight`; bindings apply the value and persist across reload (`openpencil tool call node_bindings FILE --args '{"id":"0:6"}'`) |
| S6 Text style and line-height units | **PASS as variables** | No text styles on stable (N4 dropped). Typography is `fontName` + bound `fontSize`/`letterSpacing`/`lineHeight`. Line height and letter spacing are `{unit:'PIXELS', value}`, so convert ratio x size to pixels in the builder; weight is the style name (`Regular`, `Medium`, `Bold`). A fill binds with `fills/0/color` |
| S7 Effect style, two drop shadows | **PARTIAL** | Two literal `DROP_SHADOW` effects can be set on a node (`effects=[{type,color,offset,radius,spread,visible,blendMode}]`). **No effect style, and no variable binding for any effect field** (`effects/0/color|radius|offsetX|offsetY|spread` all rejected). Elevation therefore stays literal on each node: the one allowed exception to the no-literal rule, enforced by a lookup table in `prelude.js` and audited against `tokens.json` |
| S8 Icons | **PASS via SVG (route b)** | `figma.createNodeFromSvg(svgFromGitSource)` -> 24x24 frame with a vector; fill binds with `fills/0/color`; `constraints={horizontal:'SCALE',vertical:'SCALE'}` settable; `createComponentFromNode` then `createInstance().resize(48,48)` works. Preferred over `insert_icon` because it is offline, exact to `@material-design-icons/svg@0.14.15` and keeps all 29 names. `insert_icon` also works (frame + vector, network) |
| S9 Scale, about 3,000 nodes | **PASS** | 3,006 nodes (frames, rectangles with bound fills, instances) built in 1.1 s; `.fig` 46 KB; PNG export 2.6 s |
| S10 Component properties and slots | **PASS (TEXT, BOOLEAN, slot)** | see the stable-API table; INSTANCE_SWAP via `figma.exposeInstanceSwap(slots, candidates, name)` untested |
| S11 Status | **N/A** | no `setStatus` on stable (N7 dropped) |
| S12 Behaviours | not run | tools `get_behaviour`/`set_behaviour` exist; Tier 3 only |
| S13 Slot filling per instance (WP2.4 group 4) | **PASS** | `component.createSlot()` returns a `SLOT` child named `Slot` (100x100 by default; property `Slot#prop:...` of type `SLOT`). `instance.children[0].appendChild(otherInstance)` fills the instance's own slot: after `eval -w` and a second `eval`/`tree` the slot still holds the `Btn` instance, the main's slot stays empty, and the exported PNG renders it. Not tried: slot content surviving a variant swap, resizing the slot to hug its content, INSTANCE_SWAP. A slot-based `Dialog` shell is feasible, but the four dialogs are built as four named components (audit and screens use those names), on a script-local shell helper |

## Findings (2026-11-07)

- **Docs are ahead of the stable release.** `https://openpencil.dev/llms-full.txt` documents `figma.variables.*`, `setBoundVariableForPaint`, `createVariableAlias` and `node.setExplicitVariableModeForCollection`. In the installed `@open-pencil/cli` 0.16.0 (latest stable) none of these exist: `typeof figma.variables` is `undefined` and a search of the package finds no `createVariableAlias` or `setBoundVariableForPaint`. The headless `figma` is the lower-level `FigmaAPI` (`createVariableCollection(name)`, `createVariable(name, type, collectionId, value)`, `bindVariable(nodeId, field, variableId)`, `graph.addMode`, node `explicitVariableModes`).
- npm has `0.17.0-beta.1` and `0.17.0-beta.2` (2026-11-04), which probably match the docs. Unverified.
- Headless has no blank-document command (`documents new` needs the running app). A seed works: `echo '<div></div>' > seed.html && openpencil import seed.html -o seed.fig`.
- S2 is not run. A first attempt wrote a variable value for an undefined mode ID, which makes the file unreadable ("Unknown mode"). Scratch file only; nothing in the repo is affected.
- Decision (user, 2026-11-07): stay on stable 0.16.0 if possible. Findings below.

## Stable 0.16.0: what the API actually is (probed 2026-11-07)

Source of truth: typed declarations in `$(npm root -g)/@open-pencil/cli/node_modules/@open-pencil/core/dist/figma-api/*.d.ts`, plus `openpencil tool list|describe`. `llms-full.txt` describes the 0.17 beta; do not copy its calls.

| Need | Stable 0.16.0 route | Status |
|------|---------------------|--------|
| Blank file | `echo '<div></div>' > seed.html; openpencil import seed.html -o seed.fig` (the seed has one stray `div` frame to delete) | works |
| Tokens with modes | `openpencil tool call import_design_tokens FILE --args-file a.json --write` with `{"files":[{"path":"Color/Light.tokens.json","text":"..."},{"path":"Color/Dark.tokens.json","text":"..."}]}`; folder = collection, file = mode | works: `Color` with modes Light, Dark |
| Variables by script | `figma.createVariableCollection(name)`, `figma.createVariable(name, type, collectionId, value)`, `figma.setVariableValue(varId, modeId, value)`; `figma.getLocalVariables(type)`, `getLocalVariableCollections()`; collection has `modes[{modeId,name}]`, `defaultModeId`; `figma.graph.createMode(collectionId, name)` (returns the new mode id; `graph.addMode(collId, modeId, name, source)` returns nothing and `addMode(collId, "Dark")` makes an unnamed mode with id "Dark"), `figma.graph.renameMode(collId, modeId, name)` | works (the call takes ids, not objects) |
| Bind variable | `figma.bindVariable(nodeId, 'fills/0/color', varId)` (also `unbindVariable`); no `node.setBoundVariable`, no `setBoundVariableForPaint` | works |
| Explicit mode on a frame (S2) | `figma.graph.updateNode(frameId, { variableModes: { [collectionId]: modeId } })`; read back with `node.explicitVariableModes` / `resolvedVariableModes` | **PASS**: nested frame bound to `color/bg` rendered white by default and black under a parent set to Dark (PNG checked). No `setExplicitVariableModeForCollection`. Instance inheritance not yet tested. |
| Text styles, effect styles (N4) | `textStyleId` exists on text nodes, but there is no create call, the scene graph has no style store, `import_design_tokens` reports styles "added" yet `openpencil tokens --format dtcg` writes no `styles.tokens.json`. | **Not available**: fall back to bound variables (size, spacing, radius) plus per-node font settings; shadows set per node with literal-free values only if variables can bind effect fields (unprobed) |
| Component properties (N2) | `component.addComponentProperty(name, 'TEXT'/'BOOLEAN', default)` returns the key (`Label#prop:...`); `textNode.componentPropertyReferences = { characters: key }`; `instance.setProperties({[key]: value})` | works for TEXT and BOOLEAN; INSTANCE_SWAP via `figma.exposeInstanceSwap(slots, candidates, name)` untested |
| Slots (N3) | `component.createSlot()` returns a frame named "Slot"; tool `create_slot` | works |
| Variants | `figma.combineAsVariants`, `instance.swapComponent` exist | S4 not run |
| Icons (N5) | `openpencil tool call insert_icon FILE --args '{"name":"ic:baseline-home","size":24}' --write` | works headless (network); result is a frame `baseline-home` with a vector child, not a swappable Icon node. Run without FILE, it tries the desktop app and times out after 20 s. |
| Status (N7) | no `setStatus` in `openpencil` or `figma` | **Not available** on stable |
| Behaviours (N8) | tools `get_behaviour`, `set_behaviour` exist | untested |
| Lint presets | `--preset recommended|strict|accessibility` | confirmed |
| Export node | IDs from `openpencil tree` after reload differ from IDs returned inside `eval` | use `tree` IDs |

Consequence for the plan: N1 (modes), N2, N3, N5 are possible on stable. N4 (text and effect styles) and N7 (status) are not, so D8 falls back for those two. Still unprobed on stable: instance mode inheritance, bound `fontSize`/`itemSpacing`/radius fields, font loading (S3), per-corner radius names, effect-variable binding.

## Gate G0 (2026-11-07): GO on stable 0.16.0

Required spikes S1, S2, S4, S5, S6, S9 and headless S3 pass. Standing consequences for later phases:
1. N4 (text and effect styles) and N7 (status) are dropped; typography is bound variables plus per-node font settings; elevation is literal shadows from a table.
2. Text overrides do not survive `swapComponent`; screens set text through component properties.
3. Icons come from the git SVG sources through `createNodeFromSvg`.
4. Font checks: judge by exported PNG; run `get_font_status` in the app (WP3.4).
5. Seed a blank file with the `import` trick and delete the stray frame.
6. Dark clones and the scrim rule use `graph.updateNode(..., {variableModes})`, and the audit reads `explicitVariableModes`.
7. Not probed: INSTANCE_SWAP properties, `Dialog` slot filling per instance, headless `import_design_tokens` with 44+ tokens.

## Per-child alignment in auto layout (probed 2026-11-10, stable 0.16.0)

Stable 0.16.0 supports per-child alignment. A child of a vertical auto-layout frame takes `child.layoutAlign = 'MAX'` (the layout engine reads it as `layoutAlignSelf`; `figma-api/overrides.js` maps `layoutAlignSelf` to `layoutAlign`). Other values seen in the built file: `STRETCH` and `INHERIT`. In `Chat`, the `Role=User` message (width 320) in the 390 px `Messages` region with `spacing/md` padding lands at x 58, so its right edge is 12 px from the board edge. The dark clone keeps `layoutAlign` and the position after save. The wrapper-row fallback is not needed.

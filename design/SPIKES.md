# Phase 0 spikes

Each entry: PASS / FAIL / UNCONFIRMED, the API used, the workaround. Order: S2 first.
Gate G0 needs S1, S2, S4, S5, S6, S9 and headless S3.

| Spike | Status | API / finding |
|-------|--------|---------------|
| S2 Mode inheritance | not run | |
| S1 stdin round trip, 1 MB payload | not run | |
| S3 Fonts (headless PNG; app `get_font_status`) | not run | |
| S4 combineAsVariants, createInstance, swapComponent | not run | |
| S5 Layout and sizing field names, bound padding/gap/radius | not run | |
| S6 Text style and line-height units, text fill binding | not run | |
| S7 Effect style, two drop shadows | not run | |
| S8 Icons: Iconify vs createNodeFromSvg (headless) | not run | |
| S9 Scale, about 3,000 nodes | not run | |
| S10 Component properties and slots (headless) | not run | |
| S11 Status (`setStatus`) | not run | |
| S12 Behaviours (`getBehaviour`) | not run | |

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
| Variables by script | `figma.createVariableCollection(name)`, `figma.createVariable(name, type, collectionId, value)`, `figma.setVariableValue(varId, modeId, value)`; `figma.getLocalVariables(type)`, `getLocalVariableCollections()`; collection has `modes[{modeId,name}]`, `defaultModeId`; `figma.graph.addMode(collectionId, name)` | works (the call takes ids, not objects) |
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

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
- Decision needed before more spikes: build on stable 0.16.0's low-level API, or pin 0.17.0-beta.2.

# Migrate the Alpaca design system from Penpot to OpenPencil

Status: COMPLETE on 2026-11-07 (Tier 1, Tier 2, Phase 3 and Phase 4 done; Tier 3 not started; see "Outcome" below). 

History: draft v5 (stable 0.16.0 amendments, section 2a). Stress-tested (Appendix C), graded (Appendix D), and updated with the user's decisions of 2026-11-07 (section 1) and the native-first rule (D8, section 4a). Date: 2026-11-07. Branch: `main`.
Owner: Andrew. Executor: a fresh Claude Code session plus scoped sub-agents.

## Outcome (2026-11-07)

- Built: 117 variables in 5 collections, 33 icons (the plan's 29 plus the 4 Flutter icons the Penpot design lacked), 30 components, 4 foundations boards, 17 light screens and 17 dark clones, `Components (Dark)`, the cover and section labels. Source is `design/build/*.js`; `design/out/alpaca.fig` is the generated snapshot. How to use it: `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`; deviations, accepted visual differences and Phase 3 results: `design/README.md`.
- Verified on the final build: audit 0 failures on all 70 audited boards (icon components are not audited), `file-check` 0 failures, `parity.py` 0 mismatches, `./scripts/verify.sh` exit 0 (re-run after the icon rebuild: 15 packages, analyze clean, all tests pass). Gate G3 (contact sheet) accepted by the user.
- Decisions made along the way: stay on stable 0.16.0 (so no text or effect styles, N4 and N7 dropped); stroke weight bound to a `Border` width token; dark mode as variable modes (D2).
- D5 resolved: the user ruled the Penpot file no longer relevant and OpenPencil is the design file. Penpot was only read, apart from one export setting added to a board while diagnosing the exporter and reverted (`exports=[]`).
- After the migration: the contrast and touch-target fixes of 2026-11-07 (Flutter palette, design bindings, 48 px hit areas, audit overrides); see `design/README.md`. Accessibility lint went from 82 contrast and 14 touch-target errors to 0 and 7.
- Not done: WP0.1's push delivery test (no Remote Control in this session; questions were asked in chat instead). Tier 3 (WP5.1 behaviours and Preview) is optional and not started.

Out of scope: Flutter changes. `shared/ui_kit` is already verified against the design tokens and stays untouched except for the read-only parity check in WP3.3.

## 0. How a fresh session uses this document

1. Preconditions: this file is committed to `main` before any isolated worktree is created (worktrees branch from commits, not from the working tree); the four design-system docs already are. Leave `docs/design-system/HANDOFF.md` untracked: it holds the Penpot connection URL. Check `git status` first.
2. Read sections 1 to 5 fully, then the work package (WP) you are assigned, then `docs/design-system/PENPOT_IMPLEMENTATION.md` (Penpot recipes and pitfalls) and `docs/design-system/DESIGN_SYSTEM.md`. `HANDOFF.md` is untracked working notes and not needed. A Penpot connection credential lives in `~/.claude.json`: never open that file, and never paste, print, commit, or put the credential in a brief in any form (the grep below only catches the connection-URL shape, so the rule is what protects a bare token). Before every commit run `git grep -nE "mcp/stream\?[a-zA-Z]+=[A-Za-z0-9]"` (the shape of the connection URL with its credential) and expect no match.
3. Delegation rules (from `~/.claude/CLAUDE.md`, restated because they bind here):
   - Narrow, fully specified edits: `scoped-edit`. PR-sized chunk of this plan: `builder`. Read-only search: `Explore`. Running verify commands: `test-runner` (reports output only, never fixes).
   - **Tool access (checked against this session's agent definitions):** `builder` and `scoped-edit` have Read, Edit, Write, Grep, Glob, Bash. `test-runner` has Bash, Read, Grep, Glob (it cannot write files). None have MCP tools (checked in `~/.claude/agents/{builder,scoped-edit,test-runner}.md`). `general-purpose` and `claude` have all tools including MCP. So: anything that needs Penpot or OpenPencil **MCP** tools goes to `general-purpose`; anything that can use the headless CLI (`openpencil ...` through Bash) can go to `builder`.
   - Image checks: `builder` can look at a PNG with Read, so the headless loop is `openpencil eval ... -w`, then `openpencil export file.fig --node <id> -o out.png` (`--node` exports one board; default is all top-level nodes), then Read the PNG next to the Penpot baseline.
   - Tell every worker its worktree: main, shared, or its own isolated worktree. Workers never create worktrees. Isolated worktrees are used only where section 6 says so.
   - `general-purpose` and `claude` are built-in agent types with no definition file; their all-tools access is as listed in this session's agent list (not a file read). If a spawned agent lacks an MCP tool, treat it as UNCONFIRMED and fall back to the headless CLI.
   - A worker other than `builder`/`scoped-edit` must be told to stop and report on ambiguity and to quote the verify command's real output.
4. "Done" means the WP's verify command ran and its output is quoted.
5. Each deliverable passes `rigor:grade-loop` before it is called done (user rule). Commit in logical chunks with the attribution trailers from the session's system reminder. Nothing is pushed (no remote).
6. Never ask the Penpot tab to do a long job: stop and report if it reports "suspended" (see Phase 1).
7. **The user is usually away from the keyboard and answers after a push notification.** A push reaches a phone only when the session runs with Remote Control or as a cloud session (per Claude Code's tools reference, `PushNotification` otherwise sends a desktop notification only). So:
   - Start the executing session with Remote Control enabled (or as a cloud session) and load the tool with `ToolSearch` query `select:PushNotification`.
   - WP0.1 sends one test push ("OpenPencil migration: delivery test, no reply needed") and records the tool's result in `design/README.md`. If the result says Remote Control is inactive, or that only a desktop notification was sent, treat the user as unreachable: write the pending question to `design/WAITING.md` (what is blocked, the options, a recommendation, the file to read), put it at the top of your final message, and stop. Never wait silently for an answer that cannot arrive.
   - Send a push at: Gate G0 result (go/no-go), the Tier 1 checkpoint, any blocker that needs the user (Penpot tab suspended, a failed spike, an unexpected cost or scope change), and completion. One decision per message, naming the file to read. No progress chatter. While waiting do only work that does not depend on the answer. Never act on an assumed answer.

## 1. Goal, decisions, non-goals

Goal: the Alpaca design system lives in OpenPencil (`.fig`), token-bound, and can be rebuilt from scripts in git, so it no longer exists only inside a running editor. It is a **native rebuild, not a pixel copy**: where OpenPencil has a feature that expresses the same design more directly (variable modes, component properties, slots, text and effect styles, Iconify icons, sections, status labels, behaviours), use it, provided the result still matches the Penpot baseline visually (D8).

Decisions (defaults; the user may overturn any before Phase 2):

| # | Decision | Default and why |
|---|----------|-----------------|
| D1 | Source of truth | Build scripts (`design/build/*.js`, data inline) plus raw reference dumps in git; `design/out/alpaca.fig` is generated and committed once at cutover. A separate normalised JSON spec layer is **dropped** (operator and adversary both flagged its cost and fidelity risk); scripts carry their own data. |
| D2 | Dark mode | One `Color` collection with modes `Light` and `Dark`; dark frames are clones of the light frames with `setExplicitVariableModeForCollection(Color, Dark)`. The Penpot `colorDark.*` workaround is not copied. Deliberate deviation from "copy everything". Gated by spike S2. |
| D3 | Target project | Upstream `open-pencil/open-pencil` (npm `@open-pencil/cli` and `@open-pencil/mcp`, both 0.16.0 on 2026-11-07, MIT). `jrabau/open-pencil` is a stale fork (last push 2026-03-07); do not use it. Pin the exact version in WP0.1. **Stay on stable 0.16.0** (user, 2026-11-07); do not use the 0.17 betas. The public docs describe the beta, so section 2a and `design/SPIKES.md` hold the real stable API. |
| D4 | Fonts | Figtree 400/500/700 and Geist Mono 400 via the app's Fontsource provider. |
| D5 | Penpot after cutover | Archive, never delete without the user's explicit yes. |
| D6 | Baseline PNGs | Untracked (`design/baseline/` in `.gitignore`); they are reference material, not deliverables. |
| D7 | Scope tiers | Tier 1 first, checkpoint, then Tier 2 (section 6). The user decides at the checkpoint whether to continue; Penpot stays the reference for anything not yet migrated. |
| D8 | Native-first | Use OpenPencil standards and features where appropriate (section 4a). Every deviation from the Penpot structure is recorded in `design/README.md` under "Native choices" with its reason. Visual parity with the baseline is the acceptance test; structure may differ. |

**Decision log (user, 2026-11-07):** (1) do the migration, using OpenPencil standards and features where appropriate; (2) D2 accepted (variable modes replace dark boards); (3) the token and time budget is acceptable, the user is away from the keyboard and answers after a push notification (see section 0, item 7). D1, D3 to D7 stand as the defaults. The `.fig` is committed once at cutover.

Non-goals: Flutter restyling; visual redesign; collaboration; OpenPencil Cloud; a tool-neutral spec format for a future migration.

## 2. Facts about OpenPencil

Sources: README of `open-pencil/open-pencil` (via `gh api repos/open-pencil/open-pencil/readme`) and `https://openpencil.dev/llms-full.txt`, both fetched 2026-11-07. Refetch before relying on a row; do not trust this table blindly. `llms-full.txt` is not in the repo (about 700 KB); download it into the session scratch directory.

CONFIRMED in those sources:

| Fact | Source |
|------|--------|
| MIT; desktop app (Tauri), CLI, MCP; `npm install -g @open-pencil/cli`; `claude mcp add --scope user open-pencil -- openpencil-mcp` | README |
| `openpencil eval [file] [-c CODE \| --stdin] [-w \| -o OUT] [--json]` runs JavaScript with a Figma-compatible `figma` global, headless; `cat x.js \| openpencil eval f.fig --stdin --write` | docs CLI reference |
| MCP tool `eval` exists over **stdio only**; it is disabled in HTTP mode. Agents must use stdio `openpencil-mcp`, not `127.0.0.1:7600/mcp` | docs MCP server |
| README CLI commands: `tree`, `find`, `node`, `info`, `query` (XPath), `export` (png, jpg, svg, pdf, jsx, ...), `convert`, `lint`, `analyze`, `variables`; every command takes `--json` | README |
| Variables: collections with modes; `setValueForMode`; aliases; `setBoundVariable`, `setBoundVariableForPaint`, `setBoundVariableForEffect`; `node.setExplicitVariableModeForCollection` | docs Plugin API list |
| `openpencil.bindVariable(node, field, variable)` uses OpenPencil field names (`paddingLeft`, `fills/0/color`, `effects/0/radius`) | docs scripting |
| Components: `createComponent`, `createComponentFromNode`, `combineAsVariants(components, parent)` (names `State=On, Size=Large`), `component.createInstance()`, `instance.swapComponent`, `variantProperties` | docs |
| Text and effect styles: `createTextStyle`, `createEffectStyle`, `textStyleId`, `effectStyleId` | docs |
| `figma.createNodeFromSvg(svg)`; `figma.loadFontAsync`; desktop fonts: system plus Google Fonts, Fontsource, Bunny, Fontshare; missing family falls back to Inter | docs |
| Layout via Yoga: direction, gap, padding, alignment, sizing; W3C design-token import/export | docs |
| Not yet Figma-compatible: library variables, extended collections, variable bindings on layout grids | docs |
| `eval` is its own environment: do not assume editor internals or package imports exist in it | docs |

Also CONFIRMED in the docs (UI features; scripting access per the spikes): component properties of type TEXT, BOOLEAN, INSTANCE_SWAP and slots, behaviours with live Preview, statuses, Iconify icon picker, lint presets Recommended / Strict / Accessibility (`openpencil lint --preset`; the docs show `--preset strict` only, so WP0.1 confirms the exact value for the Accessibility preset with `openpencil lint --help`).

The Iconify set `ic` is "Google Material Icons", licence Apache-2.0 (`https://api.iconify.design/collections?prefixes=ic`, fetched 2026-11-07). Icon placement needs network access to the Iconify API (docs).

Local state, checked 2026-11-07: `openpencil-mcp` is installed (`/Users/andrew/.nvm/versions/node/v24.3.0/bin/openpencil-mcp`); the `openpencil` CLI was not on `PATH`.

UNCONFIRMED, settled by the Phase 0 spikes (section 6): script creation of TEXT, BOOLEAN and INSTANCE_SWAP properties and slots (S10); scripted Iconify icons (S8); instances inheriting an explicit mode from a parent frame; bound variables re-rendering on a mode change; headless font loading (S3); variant switching beyond `swapComponent`; sizing and per-corner radius field names; text-style line-height units; scale (about 3,000 nodes); stdin payload size limits.

## 2a. The stable 0.16.0 API (probed 2026-11-07, authoritative over section 2)

Section 2 quotes the public docs, which describe 0.17. On 0.16.0 `figma.variables`, `setBoundVariableForPaint`, `createVariableAlias`, `node.setBoundVariable`, `setExplicitVariableModeForCollection`, `setStatus` and style creation do not exist. Use instead (details and caveats in `design/SPIKES.md`):

- Blank file: `openpencil import seed.html -o seed.fig` with `<div></div>` (delete the stray frame).
- Tokens: `openpencil tool call import_design_tokens FILE --args-file a.json --write`; folder = collection, file = mode (`Color/Light.tokens.json`, `Color/Dark.tokens.json`). Or script it: `figma.createVariableCollection`, `figma.graph.createMode(collectionId, name)` (returns the new mode id; `graph.addMode(collId, modeId, name, source)` returns nothing and `addMode(collId, "Dark")` makes an unnamed mode with id "Dark"), `figma.graph.renameMode(collId, modeId, name)`, `figma.createVariable(name, type, collectionId, value)`, `figma.setVariableValue(varId, modeId, value)`.
- Bind: `figma.bindVariable(nodeId, field, varId)`, fields as in `fills/0/color`.
- Explicit mode: `figma.graph.updateNode(frameId, { variableModes: { [collectionId]: modeId } })`. S2 passes.
- Component properties: `component.addComponentProperty(name, 'TEXT'|'BOOLEAN', default)`, `node.componentPropertyReferences`, `instance.setProperties`. Slots: `component.createSlot()`.
- Icons: `openpencil tool call insert_icon FILE --args '{"name":"ic:baseline-home","size":24}' --write` (network; without FILE it waits on the desktop app).
- Node IDs returned inside `eval` differ from IDs after reload; use `openpencil tree`.
- Every OpenPencil call lives in `prelude.js`, so a later move to a newer version touches one file.

## 3. What exists in Penpot (source inventory)

File "Alpaca Design System". Re-measure in WP1.1; counts below are from the build session.

Tokens (three always-active sets): `color/light` (44 `color.*`), `color/dark` (44 `colorDark.*`, the same names), `core` (44: spacing 13, radius 10, elevation 5, typography 16). `DESIGN_SYSTEM.md` also lists `elevation.none` (no shadow); Penpot has no such token and OpenPencil needs none (no effect style = flat). The Flutter **dark** shadows (`darkElevation1`-`3` in `app_shadows.dart`, e.g. level 1 `0 1px 2px a.20, 0 1px 3px a.24`; there are no dark levels 4 and 5) differ from the light ones, and `DESIGN_SYSTEM.md` lists different dark values again (level 1 `0 1px 2px a.20, 0 2px 4px a.24`, plus levels 4 and 5): Dart wins, `tokens.json` records it, and the doc should be fixed separately; the Penpot design used the light shadows on dark boards, and so does this plan (known gap, recorded in `design/README.md`). In OpenPencil that is 44 colour variables with two modes each (88 values), 13 spacing, 10 radius. Typography tokens carry family, size, weight, line-height ratio and pixels (`lineHeightPx` in `tokens.json` is the value to apply, since OpenPencil takes `{unit:'PIXELS'}`), letter spacing in px. Elevation tokens are shadow arrays. Authoritative values: `shared/ui_kit/lib/src/{colors,spacing,shapes,shadows,typography}/*.dart` and `docs/design-system/DESIGN_SYSTEM.md`.

Pages: `Design System` (four foundations specimen boards `Colors`, `Colors (Dark)`, `Typography`, `Spacing, Radius & Elevation`; components; 29 `ic_*` icons; `Components (Dark)`; labels), `Screens` (17 light screens, 17 dark clones, 390x844, row labels), `Cover` (one 1280x720 board).

Components: **15 variant sets** and **15 single components**, not 30 sets.
- Variant sets [property: values]: `Button` [Type: Primary, Secondary, Tertiary; State: Default, Disabled], `Card` [Elevation: Default, Elevated], `Message` [Role: User, Assistant, Streaming, Thinking], `Status line` [Status: Reachable, Unreachable, Testing], `Banner` [Kind: Error, Info], `App bar` [Kind: Home, Detail, Refresh], `FAB` [Label: New chat, Add server], `Icon button filled` [State: Enabled, Disabled], `Field` [State: Default, Error], `Segmented backend` [Selected: Ollama, LM Studio], `Model selector` [State: Closed, Open], `Server card` [Active: Yes, No; Status: Reachable, Unreachable], `Model card` [Loaded: No, Yes], `Discovered server card` [Kind: Ollama, Other], `Spinner` [Size: 14, 20, 24].
- Single: `Chip`, `Empty state`, `Text Field`, `Search Bar`, `Search field`, `Pull bar`, `Chat input`, `Chat session card`, `Home tile`, `Pull progress`, `Proxy editor`, `Dialog confirm delete`, `Dialog server edit`, `Dialog system prompt`, `Dialog model load`.
- Icons: 29, from `@material-design-icons/svg@0.14.15` (Apache-2.0); names and the mapping rule are in `PENPOT_IMPLEMENTATION.md`, Icons.
- Screens (Penpot board names): `Home`, `Chat sessions`, `Chat sessions (empty)`, `Chat sessions (error)`, `Chat`, `Chat (empty)`, `Chat (no models)`, `Models`, `Models (pulling)`, `Models (empty)`, `Servers`, `Servers (discovered)`, `Servers (empty)`, `Dialog: delete chat`, `Dialog: add server`, `Dialog: system prompt`, `Dialog: load model` (each with a ` (Dark)` clone). The variant-set properties above come from the Penpot build; WP1.4 re-reads them and the dump overrides this list.

Not copied from Penpot: the `colorDark.*` naming, hex fallback fills, variant-container stray property rows, stale text widths, `layoutChild.absolute` workarounds. Read the resolved, token-bound state.

## 4. Target design in OpenPencil

| Penpot | OpenPencil |
|--------|------------|
| `color.<name>` and `colorDark.<name>` | COLOR variables `color/<name>`, collection `Color`, modes `Light` (default) and `Dark` |
| `spacing.*`, `radius.*` | FLOAT variables `spacing/<name>`, `radius/<name>` in collections `Spacing`, `Radius` |
| `text.*` typography | text styles `text/<name>` (units fixed by S6) |
| `elevation.level1..5` | effect styles `elevation/level<n>` (two drop shadows each) |
| component set + variants | set from `combineAsVariants`; main names `Prop=Value, Prop=Value` |
| `ic_<name>` | component `Icon/<name>`, 24x24, scaling constraints, fill bound to `color/textTertiary` |
| nested instance colour overrides | fill variable overrides |
| dark clones | clones with explicit `Dark` mode |
| layout and sizing | `layoutMode`, `itemSpacing`, padding, `primaryAxisAlignItems`, `counterAxisAlignItems`, fixed/hug/fill (names fixed by S5) |

### 4a. Native-first choices (D8)

Defaults, each subject to a spike or the per-component baseline comparison; a choice that fails parity falls back to the plain equivalent and is recorded.

| # | Native feature | Use for | Replaces in Penpot |
|---|----------------|---------|--------------------|
| N1 | Variable **modes** (`Color`: Light, Dark) | all dark rendering | `colorDark.*` set, dark colour overrides |
| N2 | **Component properties** (TEXT, BOOLEAN, INSTANCE_SWAP) | Titles, subtitles and labels as TEXT properties (`Card`, `Server card`, `Model card`, `Chat session card`, `Home tile`, `Empty state`, `Banner`, buttons); optional parts as BOOLEAN (`Chip` on `Server card`, `Retry` on `Banner`, loaded row); icons as INSTANCE_SWAP (`App bar`, `Server card` actions, `Chat input`) | text overrides by child name, detached cards, hand-edited icon instances |
| N3 | **Slots** | one `Dialog` shell (title, body slot, actions slot) that the four dialogs fill, if S10 passes; otherwise keep four dialog components | four near-duplicate dialog components |
| N4 | ~~Text styles and effect styles~~ **Dropped on stable 0.16.0** (no create call, nothing persisted; see 2a). Fallback: typography and elevation as bound variables plus per-node font settings, as far as spikes S5 to S7 show binding works | typography and elevation | typography and shadow tokens |
| N5 | **Iconify icons**; on stable 0.16.0 only `tool call insert_icon` works (a frame with a vector child, not a swappable Icon node; see 2a). Original intent: **Iconify `Icon`** nodes (set `ic`, Google Material Icons, Apache-2.0), placed through the `render` JSX tool or the API if S8 shows it can be scripted; each remembers which icon it is and can be swapped in the Design panel | the 29 icons | 29 hand-imported SVG components. Fallback: `createNodeFromSvg` as in the v3 plan |
| N6 | **Sections** (`createSection`) | labelling and grouping boards on `Design System` and `Screens` | floating text labels |
| N7 | ~~Status labels~~ **Dropped on stable 0.16.0** (no `setStatus`); fallback is a pass checklist in `design/README.md`. Original: (`openpencil.setStatus` in `eval`; MCP `set_status`; `devStatus`) | mark each component and screen Ready for dev once its baseline comparison and audit pass | none (new) |
| N8 | **Behaviours** (`set_behaviour`, Reka UI) and **Preview** | Tier 3 only: `Button`, `Text Field`, `Field`, `Search field` as live controls | none (new; not needed for Flutter) |
| N9 | **Lint** `accessibility` and `strict` presets, `openpencil analyze` | extra audit pass, report only (real touch-target and contrast findings go to the user, they do not fail the build) | none (new) |
| N10 | **W3C design-token export** | after the build, export tokens to `design/out/tokens/` as a deliverable | none (new) |

Scrims (the 0.45-opacity overlay on the dialog boards) must stay dark in light and dark boards: bind the scrim fill to `color/surfaceContainerLowest` and set the scrim node's explicit mode to `Dark`, in both the light and the dark clone.

Rule carried over: no literal colour, padding, gap, radius or shadow in components or screens; everything binds a variable or style. WP3.1 enforces it against the dumps.

## 5. Repository layout

```
design/
  README.md             how to build and verify; pinned OpenPencil version
  SPIKES.md             Phase 0 results
  ref/                  raw Penpot dumps (one JSON per top-level board) and token dump
  build/
    prelude.js          helpers (variables, bind, styles, frame/text factories, font loader, idempotent lookups)
    10-tokens.js  20-icons.js  30-components.js  35-foundations.js  40-screens.js  50-dark-and-labels.js
    run.sh              cat prelude + phase | openpencil eval FILE --stdin -w; `all` runs every NN-*.js in numeric order
  verify/
    audit.js            through eval, against design/ref dumps: bindings, component, variant and instance counts, placeholders (prints JSON)
    file-check.js       through eval: variables, text styles and effect styles compared with design/ref/tokens.json (line-height ratios converted to the S6 units)
    parity.py           source check: design/ref/tokens.json versus the Dart constants
  baseline/             Penpot PNG exports (untracked: one line `design/baseline/` in the repo-root `.gitignore`, D6)
  out/alpaca.fig        generated, committed at cutover
```

## 6. Phases and work packages

Order: P0 (gate) -> P1 -> P2 -> P3 -> P4. Tiers (D7):
- **Tier 1:** tokens and styles; icons; **all 30 components** (WP2.4 builds them in one pass); the `Colors` and `Typography` foundations boards; the screens `Home`, `Chat sessions`, `Chat`, `Models`, `Servers` and `Dialog: add server`; the dark proof on `Chat` and `Servers` (explicit `Dark` clones).
- **Tier 2:** the remaining 11 screens, all other dark clones, the `Colors (Dark)` and `Spacing, Radius & Elevation` boards, `Components (Dark)`, labels, cover.
- Checkpoint after Tier 1: the user chooses to continue, stop, or return to Penpot for the rest.

Standard commands (all run from the repo root; `FILE` is the scratch or output `.fig`):

| Purpose | Command |
|---------|---------|
| Run one build phase | `design/build/run.sh FILE 30-components` (cats `prelude.js` plus `build/30-components.js` into `openpencil eval FILE --stdin -w`) |
| Run the full build | `design/build/run.sh design/out/alpaca.fig all` |
| Export one board | `openpencil export FILE --node <id> -o design/out/<name>.png` |
| List variables | `openpencil variables FILE --json` |
| Built-file token check | `openpencil eval FILE --stdin --json < design/verify/file-check.js` |
| Binding audit | `openpencil eval FILE --stdin --json < design/verify/audit.js` |
| Source parity | `python3 design/verify/parity.py` |
| Lint (report only) | `openpencil lint FILE --preset strict` (also `--preset accessibility`) |
| Export tokens | `openpencil tokens FILE --format dtcg --out design/out/tokens` |
| Headless tool call | `openpencil tool call <name> FILE --args-file args.json --write` |

### Phase 0: preflight and spikes (main session, no sub-agents)

- WP0.1 Install and pin. `npm install -g @open-pencil/cli`; record `openpencil --version` and `openpencil-mcp` version in `design/README.md`; confirm the desktop app is installed and which build (D3 question); `claude mcp list` shows `open-pencil`. Verify: print the versions.
- WP0.2 Spikes on a scratch file, results in `design/SPIKES.md` (pass/fail, API used, workaround). Order matters, **S2 first**:
  - S2 Mode inheritance: collection `Color` with modes `Light`, `Dark`; a frame bound to a variable; explicit `Dark` on a parent frame turns a **nested instance's** fills dark in the exported PNG.
  - S1 `cat script.js | openpencil eval f.fig --stdin -w` round trip; payload size ceiling (test 1 MB).
  - S3 Fonts, **headless and in the app**: load Figtree 400/500/700 and Geist Mono 400, render, export, confirm glyphs are not Inter (headless `openpencil export`; in the app `get_font_status`).
  - S4 `combineAsVariants` with `Type=Primary, State=Default`; `createInstance`; variant change by `swapComponent`; text override survives.
  - S5 Layout field and sizing names; absolute child in a layout parent; bound `paddingLeft`, `itemSpacing`, uniform and per-corner radius.
  - S6 Text style Figtree (line height units); text fill variable binding on a text node.
  - S7 Effect style with two drop shadows.
  - S8 Icons, both routes, each **headless** (through `eval`, or `openpencil tool call <tool> FILE --args-file x.json --write`; the `render` JSX tool is documented for AI chat and MCP, so test whether the headless `tool call` route reaches it): (a) Iconify `Icon` by name (`ic:baseline-...` / `ic:outline-...`; network required): do all 29 names resolve, and can the colour bind to a variable; (b) `createNodeFromSvg` for a one-path and a two-path icon with fill bound and resize scaling. Pick (a) only if it works headlessly, all 29 resolve and colour binds; record the choice.
  - S10 Component properties and slots, each headless. Try the documented routes first: the JSX `property()` helper (`text={property('Message', 'Hi')}` makes a TEXT property, `visible={property('Pinned', true)}` a BOOLEAN one, `of={property('Icon', 'Star')}` on an `Instance` an INSTANCE_SWAP one) and `openpencil.createSlot(frame)` / `component.createSlot()`; then the Plugin API (`addComponentProperty` with TEXT, BOOLEAN, INSTANCE_SWAP, `componentPropertyReferences`; its documented form is for `VARIANT`). Assign per-instance values, expose a nested instance's properties. If no headless route works, N2 and N3 fall back to plain text overrides and separate dialogs.
  - S9 Scale: one script builds about 3,000 nodes (frames, text, instances, bound fills) in a scratch file; record wall time, whether `eval` finishes, and the largest stdin payload that works. Failure means phase scripts are split further (they already are per phase); record the ceiling.
  - S11 Status: resolved without a spike: no `setStatus` on stable 0.16.0 (N7 dropped).
  - S12 Behaviours: whether `openpencil.getBehaviour` / `set_behaviour` is reachable headlessly (`eval` or `tool call`). Informs Tier 3 only.
- **Gate G0:** S1, S2, S4, S5, S6 and S9 must pass (S8, S10, S11 and S12 select between native and fallback routes and do not block); S3 must pass headless, or the build moves to the stdio MCP `eval` against the open app and Phase 2 becomes serial-only (state which). S3's headless check is the exported PNG only: `get_font_status` is an MCP tool with no CLI equivalent, so it needs the app or stdio MCP. If S2 fails, stop and tell the user: D2 changes to duplicated colour variables. If S4 fails, stop. Phase 1 does not start before G0.
- Write what the spikes found (field names, traps) into `design/SPIKES.md`; every later brief points to it.

### Phase 1: reference material from Penpot (all read-only)

Phase 1 produces **raw reference only**: no normalised schema, no override diffing. Agent: `general-purpose` for the Penpot parts (MCP needed). Serial against the one live Penpot document. If the tab reports "suspended", stop, write a checkpoint line (last finished board) to `design/ref/PROGRESS.md`, and ask the user; resume from the checkpoint.

- WP1.0 Preflight: confirm the Penpot MCP is connected (`mcp__penpot-bigmac__*` listed, a trivial call returns the file name). If not, stop and tell the user (Phase 1 cannot proceed without it; fallback: Tier 1 from git sources only).
- WP1.1 Tokens dump (no Penpot needed for values): Flutter Dart files are the value source; Penpot is read only for token names and counts. Output `design/ref/tokens.json` (colours per mode, spacing, radius, elevation, typography; the dark shadow values `darkElevation1`-`3` from `app_shadows.dart` are recorded as reference only and are not built, per the known gap in section 3) and `design/verify/parity.py`, which checks that the file still matches the Dart constants (a source check; it never reads the `.fig`). Agent: `builder`. Verify: `python3 design/verify/parity.py` prints zero mismatches.
- WP1.2 Icons from the git source: `design/ref/icons.json` from `@material-design-icons/svg@0.14.15`. Agent: `builder`. Verify: 29 non-empty entries.
- WP1.3 Baseline PNGs: `export_shape` each screen, component set and foundations board into `design/baseline/`. Verify: `ls design/baseline/*/*.png | wc -l` equals the Penpot board count recorded in `design/ref/PROGRESS.md`. Agent: `general-purpose`.
- WP1.4 Raw dumps: one JSON per top-level board with the plain recursive walk in Appendix B (type, name, bound token names, size, layout, characters, children). Chunk by board; each call under 45 s. Instances are dumped as their resolved tree plus component and variant props. Agent: `general-purpose`. Verify: `ls design/ref/boards/*.json | wc -l` equals the board count, and `python3 -c "import glob,json,sys; bad=[f for f in glob.glob('design/ref/boards/*.json') if not json.load(open(f)).get('children')]; print(bad); sys.exit(1 if bad else 0)"` prints `[]`.

### Phase 2: build scripts (Tier 1, then Tier 2)

Default is **serial in one worktree**: parallel branches multiply briefs, merges and context loads, and generated `.fig` files cannot be merged (only scripts can). Parallel isolated workers are allowed only for WP2.2 and WP2.3, which are independent after WP2.1 and share no file.

Each WP's agent writes the build script with its data inline, runs it headlessly on a scratch file, exports the board and compares with the baseline PNG itself (Read both images, same viewport), and iterates until it matches. **That per-component visual comparison replaces the old end-of-project visual diff.** Agent: `builder` (headless CLI, Read for images). Briefs must cite `design/SPIKES.md` and the relevant `design/ref/` dumps.

- WP2.1 `prelude.js` (builder). Verify: a smoke script builds a bound frame in a scratch file and `openpencil export` produces a PNG.
- WP2.1b `verify/audit.js` and `verify/file-check.js` (builder; written before any build WP so `test-runner` only runs them). Each has a negative test: against a fixture file with one deliberately unbound fill and one wrong variable name, `audit.js` must report both; against a fixture with a wrong token value, `file-check.js` must report it. Verify: the two fixture runs print the expected failures and a clean fixture prints none.
- WP2.2 `10-tokens.js`: collections and variables with both modes, plus whatever spikes S5 to S7 allow for typography and elevation (N4 is dropped on stable). Verify: `openpencil variables FILE --json` lists 44 colour variables each with `Light` and `Dark` values, 13 spacing, 10 radius; `openpencil eval FILE --stdin --json < design/verify/file-check.js` reports the typography and elevation values, bound as `design/SPIKES.md` records, equal to `design/ref/tokens.json`.
- WP2.3 `20-icons.js`: the 29 icons by the route S8 chose (Iconify `Icon` nodes as shared instances/components, or `Icon/*` SVG components). Verify: `openpencil eval FILE --stdin --json < design/verify/audit.js` reports 29 `Icon/*` components, each 24x24 with a bound fill.
- WP2.4 `30-components.js` in the order primitives (`Spinner`, `Chip`, `Status line`, `Banner`, `Empty state`) -> controls (`Button`, `Icon button filled`, `Field`, `Text Field`, `Search Bar`, `Search field`, `Segmented backend`, `Model selector`, `FAB`) -> cards and bars (`Card`, `Server card`, `Model card`, `Discovered server card`, `Chat session card`, `Home tile`, `Pull progress`, `App bar`, `Pull bar`, `Chat input`, `Proxy editor`) -> messages and dialogs (`Message`, four dialogs). One worker, sequentially, because later groups instance earlier ones. Use the properties and slots of N2 and N3 where S10 passed; text, optional parts and icons become properties, so screens set values instead of editing child layers. Verify per group: `audit.js` reports the expected component and variant counts for that group, and the exported board (`openpencil export FILE --node <id>`) is viewed next to its baseline PNG and any difference is fixed or recorded in `design/README.md`.
- WP2.4b `35-foundations.js` (builder): the specimen boards built from tokens: `Colors` and `Typography` in Tier 1; `Spacing, Radius & Elevation` and `Colors (Dark)` (a `Colors` clone with explicit `Dark` mode) in Tier 2. Chips bind the variable they show. Verify: audit clean for the board; export compared with its baseline.
- WP2.5 `40-screens.js`: Tier 1 screens, then the remaining Tier 2 screens. Verify: `audit.js` clean; each screen exported and compared with its baseline.
- WP2.6 `50-dark-and-labels.js`: Tier 1 part: the dark clones of `Chat` and `Servers`; Tier 2 part: the other dark clones, `Components (Dark)` (instances of every component and variant on a `Dark` frame), section labels (as Sections, N6), cover. Verify: `audit.js` clean; each dark export differs from its light twin and matches its baseline.
- WP2.7 `run.sh` and the integrating build (main session): from a clean file the full build completes and passes the audit. A byte-identical double build is **not** required (`.fig` embeds IDs).

**Checkpoint after Tier 1.** Present the contact sheet (below) and the audit result; the user decides whether to continue.

### Phase 3: verification

- WP3.1 Binding audit, stronger than "something is bound": `design/verify/audit.js` loads the raw dump of each board and checks that the node's bound variable or style **name equals the dumped token name** (mapping `.` to `/`; in dumps of dark boards `colorDark.X` maps to `color/X` and the node or an ancestor must have explicit mode `Dark`), that no fill/stroke/padding/gap/radius/shadow is literal, every text has a text style and a bound fill, no placeholder nodes remain, instance and component counts match. Also `openpencil lint design/out/alpaca.fig --preset strict` (report only). Agent: `test-runner` (runs the scripts written in WP2.1b; it cannot edit them).
- WP3.2 Contact sheet: one export of 6 to 8 key boards (Button set, Message set, Server card set, Home, Chat, one dialog, plus the dark versions of two of them) next to their Penpot baselines. The user reviews it by eye; no numeric threshold (renderers differ). Agent: `builder` (headless export, Read).
- WP3.3 Parity, in two parts. Source parity: `python3 design/verify/parity.py`. **Built-file parity:** `file-check.js` against `design/out/alpaca.fig` compares every variable (both modes), text style and effect style with `design/ref/tokens.json`, so the Dart constants, the tokens file and the built file all agree. Plus `./scripts/verify.sh` (proves Flutter did not move). Agent: `test-runner`.
- WP3.4 Open check: `alpaca.fig` opens in the desktop app and `get_font_status` (MCP only, no CLI equivalent) shows no substituted face. Agent: `general-purpose` (MCP).
- WP3.5 Native polish (builder + test-runner): run `openpencil lint FILE --preset accessibility` and `--preset strict`, and `openpencil analyze colors|typography|spacing FILE`; write the findings to `design/README.md` (report only); record every component and screen that passed WP3.1 and its baseline comparison in `design/README.md` (N7 is dropped on stable); export tokens (N10) with `openpencil tokens design/out/alpaca.fig --format dtcg --out design/out/tokens`; verify that one token file per `Color` mode exists and `openpencil tokens design/out/alpaca.fig --json` reports `issues` empty.
- **Gate G3:** audit zero failures, parity zero mismatches, contact sheet accepted by the user.

### Tier 3 (optional, only after Phase 4 and on the user's request)

WP5.1 Behaviours and Preview (N8): `Button`, `Text Field`, `Field`, `Search field`, `Segmented backend` (as a toggle or radio group) as live controls; agent `general-purpose` (MCP `get_behaviour`) or `builder` through `openpencil.getBehaviour` in `eval` if S12 confirms it; verify that `get_behaviour` lists nothing missing. Not needed for Flutter.

### Phase 4: cutover

- WP4.1 Docs (`builder`): add `docs/design-system/OPENPENCIL_IMPLEMENTATION.md` (build/verify commands, spike findings, API traps); update `PENPOT_IMPLEMENTATION.md` with an archive banner pointing to it; fix references in `DESIGN_SYSTEM.md`, `QUICK_START.md`, `IMPLEMENTATION_SUMMARY.md`, `AGENTS.md`.
- WP4.2 Commit in chunks (build scripts and refs, `.fig`, docs). Update the memory index only with facts not derivable from the repo.
- WP4.3 Ask the user before touching Penpot (D5).

Rollback: before Phase 4 the only change outside `design/` is one line in the root `.gitignore`, so deleting `design/` and that line restores the repo. After Phase 4, `git revert` the cutover commits.

## 7. Brief template for every sub-agent

> You are doing WP{n} of `docs/alignment/2026-11-07-chore-openpencil-migration.md`. Read sections 0 to 5, the WP, and `design/SPIKES.md`. Worktree: {main | shared | your own isolated worktree}. Goal: {one sentence}. Inputs: {file paths}. Outputs: {file paths only; touch nothing else}. Verify with: `{exact command}`; quote its real output in your report. Tools you have: {Read, Edit, Write, Grep, Glob, Bash (headless `openpencil`; `builder`) | all tools including MCP (`general-purpose`)}. Rules: no code in `lib/`; do not contact any model server; do not read, print or store credentials (the Penpot connection credential lives in `~/.claude.json`; never open that file); no literal colours, paddings, gaps, radii or shadows in anything you build; if the dump, a fact or the API is ambiguous or a spike did not settle it, stop and report instead of improvising; comments only for a non-obvious "why". Report: what you built, the verify output, any deviation.

## 8. Risks and mitigations

| Risk | Mitigation |
|------|------------|
| Mode inheritance fails (S2) | G0 before Phase 1; fallback is duplicated colour variables, decided with the user |
| Headless fonts fall back to Inter (S3) | Test headless in S3; otherwise run serially against the app through stdio MCP |
| `eval` stdin size or time limits (S1, S9) | Measured in G0 (S9 builds about 3,000 nodes); split phase scripts further if needed |
| Raw dumps miss something | Per-component visual comparison against the baseline during Phase 2; audit compares against dumped token names |
| Penpot tab freezes | Phase 1 chunking, checkpoint file, stop-and-ask; Phase 1 only reads |
| 0.x tool drift | Version pinned in WP0.1; scripts keep OpenPencil specifics in `prelude.js` |
| Line-height units differ | S6; the builder converts ratio times font size when needed |
| Cost overrun | Tier checkpoint (D7); estimate below is a guess |
| Secrets leak | the `git grep -nE` connection-URL check from section 0 before each commit; briefs forbid opening `~/.claude.json`; `HANDOFF.md` stays untracked |
| Large `.fig` in git | Commit once at cutover; drop it from git if it exceeds a few MB (the build is reproducible) |

Rough effort (GUESS, not measured): Phase 0 about 1 to 2 hours, unattended except for its go/no-go push; Phase 1 under an hour if Penpot behaves; Tier 1 of Phase 2 the bulk of the work; Tier 2 smaller because it reuses the prelude and components. Total on the order of the original Penpot build or less; the operator estimated 8 to 15 million tokens, which is also a guess.

## 9. Open questions

Answered by the user on 2026-11-07: see the decision log in section 1 (migrate; D2 yes; budget acceptable; answers by push notification).

Still open, answered by the executing session without the user:
1. Which OpenPencil build is installed (desktop cask from `open-pencil/open-pencil` releases or the fork)? WP0.1 records it; if it is the fork, install upstream and tell the user by push notification.
2. Whether N2, N3, N5 are scriptable (S8, S10); the result decides native versus fallback and is recorded in `design/SPIKES.md` and `design/README.md` ("Native choices").
3. The Tier 1 checkpoint needs the user's go: send the push notification and stop there.

## Appendix B: Penpot extraction snippet

Plain recursive read, chunk by top-level board (one call per board, under 45 s):

```javascript
const walk = (s) => ({
  type: s.type, name: s.name, tokens: s.tokens || {}, w: s.width, h: s.height,
  flex: s.flex ? { dir: s.flex.dir, gap: s.flex.rowGap, padH: s.flex.horizontalPadding, padV: s.flex.verticalPadding,
                   align: s.flex.alignItems, justify: s.flex.justifyContent, hs: s.flex.horizontalSizing, vs: s.flex.verticalSizing } : null,
  chars: s.type === 'text' ? s.characters : undefined,
  children: (s.children || []).map(walk),
});
```

Variant sets: `container.variants.variantComponents()` gives `variantProps` and `mainInstance()`; identify variants by `variantProps`, never by shape name. Instance to component: `instance.component()`. Collect shapes once with `penpotUtils.findShapes`; never loop `findShapeById`. Timing and tab rules: `PENPOT_IMPLEMENTATION.md`, Large files.

## Appendix C: what the stress test changed

Cut: the normalised JSON spec layer and its schema and validators (the v1 Appendix A, now removed); the byte-identical double build; the end-of-project by-eye comparison of every board; the W3C token round trip; committing baseline PNGs; parallel isolated builders for components (kept only for tokens and icons).

Added: Gate G0 runs before any Penpot work and now includes S1 (stdin), S3 headless fonts and S9 (scale), with S2 first; a Penpot connectivity preflight (WP1.0) and a resume checkpoint; per-component visual comparison inside Phase 2; an audit that checks names against the dumped tokens; parity extended to spacing, radius, elevation and typography; Tier 1 and a checkpoint (D7); the explicit agent tool-access rule (no MCP for `builder`); the stdio-only `eval` note; a commit-first precondition for worktrees; a secrets check; version pinning; an open-in-app check; a "why migrate" question with the cheaper archive alternative.

Accepted risks: the dump-based reconstruction can still miss small overrides (mitigated by per-component comparison, not eliminated); the 0.x API may change (pinned version); token cost is a guess.

Fixed from the review: component counts (15 sets and 15 singles); colour variable count wording; `HANDOFF.md` is untracked, so it is no longer a required read; the dark-frames-versus-clones contradiction (clones with an explicit mode); the Phase 1 heading versus WP1.2; rollback after Phase 4; the unreachable `export_image` instruction for headless agents (now `openpencil export` plus Read).

Facts re-checked by the main session after the reviews: `--stdin`, `createInstance`, `setExplicitVariableModeForCollection`, `loadFontAsync` (docs); stdio-only `eval` (docs); package versions (npm); agent tool lists (this session's agent definitions).

## Appendix D: what the grading review changed (round 1 scored 67, fail)

Fixed:
- Secrets check: it matched the plan's own text and the precondition committed `HANDOFF.md`. It now greps the connection-URL shape, and `HANDOFF.md` stays untracked.
- Circular parity: tokens now have a source check (Dart versus `tokens.json`) and a built-file check (`file-check.js` reads the `.fig`).
- Missing audit owner: WP2.1b (builder) writes `audit.js` and `file-check.js` with negative tests before any build WP; `test-runner` only runs them.
- Foundations specimen boards had no build WP: WP2.4b added.
- Dark boards would fail the audit: `colorDark.X` now maps to `color/X` plus explicit `Dark` mode; the scrim rule is restated for modes.
- Tier 1 is an exact list, dialog board names are spelled out, `elevation.none` and the dark-shadow gap are recorded.
- Smaller items: `.gitignore` location and rollback wording, the template's tool list, one agent for WP3.2, `--node` in the export loop, one table of exact commands, the general-purpose tool list marked as taken from the session's agent list.

Not changed: component and variant property names for `Segmented backend` and a few sets come from the Penpot build, not the repo docs, so section 3 now says WP1.4's dump overrides it.

Round 2 scored 90 (gate PASS, no must-fix); its six advisories (layout listing, count ownership, WP2.3 and WP1.4 commands, dark shadows and line-height units, the credential rule, appendix lettering) are applied above.

v4 (2026-11-07): added D8 and section 4a (native-first), spikes S8 (Iconify) and S10 (properties and slots), WP3.5 (lint, status, token export), Tier 3 (behaviours), the notification protocol (section 0, item 7), and the user's decision log.

v4.1: graded 86 with the gate failing on push-notification delivery (Remote Control requirement, delivery test, `design/WAITING.md` fallback); advisories applied: headless requirement and documented routes for S8 and S10, S11 status spike, exact token-export command, WP5.1 agent, D8 table row, Phase 0 wording, Iconify citation.

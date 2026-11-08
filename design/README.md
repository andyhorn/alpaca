# Alpaca design system (OpenPencil)

This is the project's design file (user ruling, 2026-11-07). The Penpot file is retired; `design/ref/` keeps its dumps only as the audit baseline.

Plan: `docs/alignment/2026-11-07-chore-openpencil-migration.md`. Spike results: `SPIKES.md`.

## Pinned versions

| Tool | Version | Checked |
|------|---------|---------|
| `@open-pencil/cli` | 0.16.0 | installed globally 2026-11-07 |
| `@open-pencil/mcp` / `openpencil-mcp` | 0.16.0 | installed |
| Desktop app | OpenPencil.app 0.16.0, bundle id `net.dannote.open-pencil` (upstream author; matches CLI version) | checked 2026-11-07 |

## Push delivery test (WP0.1)

Not run and no longer needed: the migration is finished. This session had no Remote Control, so every question was asked in chat.

## Native choices

See "Deviations from the plan" and "Accepted visual differences" below (D8: each deviation from the Penpot structure is recorded with its reason).

## Known gaps

- Dark shadows: Penpot used the light shadows on dark boards, and the build keeps that: `darkElevation1`-`3` in `shared/ui_kit/lib/src/shadows/app_shadows.dart` are not built. `DESIGN_SYSTEM.md` section 5 now lists the Dart values (levels 4 and 5 are the light shadows in dark mode, as `getElevation` returns).
- Accessibility: see "Contrast and touch-target fixes" below for the current lint results.

## Deviations from the plan

- Data is injected, not inline (D1): `design/build/run.sh` prepends `const TOKENS` and `const ICONS` (from `design/ref/`) to each script, because `eval` has no `require` or `fs`.
- `.gitignore` carries two lines for `design/`: `design/baseline/` and a negation `!design/build/` (the repo ignores `**/build/`).
- Stroke weight is a bound variable (user ruling): the prelude adds a design-only `Border` collection with `border/width` = 1 and `border/widthFocus` = 2 (the Flutter theme hard-codes 1 and 2 px outlines, so `tokens.json` has no entry); `frame()` binds `strokeWeight` to it.
- Spacing, Radius and Typography collections keep the default mode name `Mode 1`; only Color has Light and Dark.
- Component phases are split by group (`30-primitives.js`, `31-controls.js`, `32-cards-bars.js`, `33-messages-dialogs.js`) instead of one `30-components.js`.

## Accepted visual differences

- Spinner: Penpot's ring is a dashed-ellipse artefact; the build draws a clean 270 degree arc (dashed ellipse, 75 percent dash).
- Banner (Info): the message wraps one word earlier than the Penpot baseline.
- Banner: the close glyph sits in a transparent 48x48 `Close button` frame (Flutter's dismiss is a 48x48 `IconButton`), so the message column is narrower than in Penpot (both variants are 88 px tall: geometry dump `"38:Banner/0:Kind=Error": [30,30,390,88]`, `"38:Banner/1:Kind=Info": [30,150,390,88]`).
- Banner: Retry is a `Button` (Tertiary) instance with a BOOLEAN `Show retry`; the Info variant has no Retry node (matching the dump, which counts 5 instances), so hiding is only exercised on Error.
- Button Disabled uses node opacity 0.38 (not a token).
- Model selector: the set's variants are spaced tighter than Penpot's stray gap.
- Field Error helper text wraps `e.g. http://` / `localhost:11434` where Penpot broke before `http` (renderer line breaking).
- FAB: the variant property is `Label` and the TEXT property is `Text` (renamed from `Label` to avoid the name clash).
- Icons: the set is 33, the Penpot 29 plus filled `cancel`, `download`, `expand_less` and `wifi` (used by the Flutter code, no board uses them yet). Icon components are not audited (no Penpot dump); `20-icons.js` builds everything in `design/ref/icons.json`.
- Model card: `Meta` text is fixed at 195 px wide (our measured natural width; Penpot's dump says 189) so the No variant does not wrap.
- Proxy editor: the nested Field is FILL width (266 px) where Penpot had a stale fixed 250.
- `Show chip` (Server card) and `Show retry` (Banner) BOOLEAN properties exist only on the variants that have the part.
- Text inside nested instances (Button, Chip, Status line, Field labels) is set with `instanceTextProp`; stable 0.16.0 cannot expose a nested instance's TEXT property on the parent.
- Pull progress bar is a fixed 80 px node (width cannot bind to a component property); screens resize it.
- `audit.js` counts `dumpNodesUnmatched`: nodes in a Penpot dump with no counterpart in the built board. It was about 59 when only the 30 components were built and is 441 on the full file (70 boards audited, 0 failures). The components-stage cause was Penpot icon `path` children (named `Vector` in OpenPencil instances); the composition of the larger number has not been broken down (unconfirmed), and it is information only, not a failure. Bindings on matched nodes are checked.
- Message Thinking: the `Tool call` text keeps the emoji from the dump (`U+1F6E0 fetch_url`); the headless renderer draws any text run that contains an emoji as blank, so the exported PNG shows an empty line there (the layer, text and size are present).
- Dialogs: nested `Field` and `Segmented backend` instances are FILL width (310 px) where Penpot kept the stale fixed 320 and overflowed the 24 px padding by 10 px; the Add server `Status line` leading icon instance is named `Icon/check_circle_outline` (the dump says `ic_check_circle_outline`).
- Dialogs are four components on a script-local shell helper, not one slot-based `Dialog` (slot filling works on stable: SPIKES S13).
- Message `Streaming` has no Message text layer (as in the dump); the Spinner row replaces it.
- Colors and Typography boards (`35-foundations.js`): the Penpot boards used literal `sourcesanspro` and off-scale sizes (18/600 headings, 12/600 names, 11 and 13 px captions, 6 px swatch gap). Every text binds the nearest `text/*` token instead: title `headlineLarge`, group headings `titleMedium` (500, not 600), swatch names and hex values and spec captions `labelSmall` (12/500, not 11/400), the intro line `bodySmall` (14, not 13); the swatch gap is `spacing/xs` (4, not 6). Boards are therefore about 11 px (Colors, 1840 vs 1829) and 38 px (Typography, 1365 vs 1327) taller than the baseline.
- Colors and Typography sit at (0, 3000) and (1240, 3000) on the page, because the dump's (0, 0) is occupied by the icon components.
- Screens (`40-screens.js`): the six Tier 1 light screens sit at x 40 + 440 per column and y 5200 + 900 per row, below the foundations boards. The scrim binds `color/textPrimary` at 0.45 opacity, as the dump and `audit.js` expect; the plan's `surfaceContainerLowest` + `Dark` rule is for the dark clone.
- Screens: `Message` instances are resized to the dump's 320 px (the component is 480) and `Model selector` to 140 px (component 240); the `Pull bar` instance is 88 px tall (dump 64) because the Hint wraps in the headless renderer. On `Models`, the third card's `Meta` text is widened to 199 px on the instance (the component's fixed 195 wraps it). The `Proxy editor` on `Servers` and `Dialog: add server` keeps the FILL field (Save sits 16 px right of the baseline). Button labels render about 8 px wider in the headless renderer than in Penpot, so centred labels (Discover Servers, Test) sit 4 px left of the baseline.
- Dark clones (`50-dark-and-labels.js`): `Chat (Dark)` and `Servers (Dark)` are `clone()`s of the light screens with explicit `Dark` on the clone root, placed 440 px to the right of the twin at the same y (x 480, y 6100 and 7900). Tier 2 later added every other light screen to `DARK_CLONES`. They inherit the light screens' differences (Message `fetch_url` row blank, Proxy editor FILL field); shadows stay the light values (Known gaps).
- Spacing, Radius & Elevation and Colors (Dark) (`36-foundations-tier2.js`): at (2480, 3000) and (3720, 3000), after Typography (x 1240 to 2360). Same token-binding substitutions as Colors and Typography (Geist 18/600 and 12/400 captions become Figtree `titleMedium` and `labelSmall`; radius captions are 12 not 11 px), so the Spacing board is 856 px tall (dump 875) and its bars start at the label column's 150 px plus the `spacing/mdLg` gap (x 206, as in the dump). Spacing bars bind `width` to the spacing variable they show; `spacing.none` has no bar (as in the dump). The elevation cards (white = `surfaceContainerLowest`) use the literal shadow table; their frames do not clip so the shadows show. `Colors (Dark)` is a `clone()` of `Colors` with explicit `Dark`; its title, hex texts and heading and name text colours are rewritten to the dark dump's (hex from `TOKENS.color.dark`, headings `textPrimary`, names `textSecondary`), so it is not an untouched clone. Its tokens are the real Dark values (Penpot's `colorDark.*` chips).
- Tier 2 screens (`41-screens-tier2.js`): the 11 light screens sit in a grid of four per row at x 40 + 920 per column and y 9700 + 900 per row (Chat (empty), Chat (no models), Chat sessions (empty), Chat sessions (error); Models (empty), Models (pulling), Servers (empty), Servers (discovered); Dialog: delete chat, Dialog: load model, Dialog: system prompt), so each dark twin fits at light x + 440. The scrim is `color/textPrimary` at 0.45, as on `Dialog: add server`.
- Tier 2 screens: `Chat (no models)` banner was 64 px tall before the Close button frame (dump 88, a stale 72 px message height in Penpot); it is now 88 px (geometry dump: `"74:Chat (no models)/1:Banner": [0,64,390,88]`). The Empty state icon is swapped per screen (`dns_outlined`, `chat_bubble_outline`): the dump's 40 px path is a Penpot bounding box artefact, the source SVGs are 18 and 20 px glyphs in a 24 px grid, so the `dns_outlined` glyph is 36 px (dump 40). The disabled send button on `Chat (no models)` is the `Disabled` variant swapped on the nested instance, with its fill and icon fill rebound by hand (a swap keeps the old override). Nested `Field` in `Dialog: load model` is FILL (310 px, dump 320). `Pull progress` percent and Cancel sit 4 px left of the baseline (renderer text widths).
- Dark clones, Tier 2 (`50-dark-and-labels.js`): all 17 light screens have a `<name> (Dark)` twin (names match the Penpot dark dumps) with explicit `Dark` on the clone root. Twin position is light x + 440, same y, except `Home (Dark)` at (1360, 5200): x 480 is the light `Chat sessions`. Dialog clones rebind the `scrim` fill to `color/surfaceContainerLowest` (opacity 0.45 kept) and set explicit `Dark` on the scrim node too (the dump and `audit.js` expect the token under a Dark ancestor, so both are satisfied). Three clone workarounds, all because overrides on nested instances are lost when a clone is saved: `Dialog: add server (Dark)` gets a fresh `Dialog server edit` instance (a straight clone fails to write: "Ambiguous instance geometry address"); `Chat (no models) (Dark)` gets a fresh `Chat input` with the Disabled send button re-applied, and a fresh `Empty state` with the `dns_outlined` icon; `Models (empty) (Dark)` and `Servers (empty) (Dark)` get a fresh `Empty state` with `dns_outlined`. Fonts are loaded for every phase by `run.sh` (see Determinism below).
- `Components (Dark)` (`50-dark-and-labels.js`): at (5000, 3000), right of the foundations row; a Dark-mode column board (`spacing/xxl` padding and gap, `color/background`) of five `row` frames of instances in the dump's order (every variant the dump shows, 53 instances). 4164 x 1452 (baseline 4164 x 1404 plus 48 px, cause not investigated).
- Cover (`60-cover.js`): at (3400, 0), 1280 x 720, built from tokens exactly as the dump (eyebrow, title, subtitle, five brand swatches, four facts).
- Section labels: stable 0.16.0 has `figma.createSection()`, and the build uses it, but as header strips only (320 x 40, no fill, named `Section: <label>` as in the dump); boards are not moved into them, because re-parenting would hide them from `find()` and make re-runs duplicate boards. The dump's two pages are remapped onto the one page: `Icons` (0, -50), `Components` (0, 270), `Foundations` (0, 2950), `Components (dark)` (5000, 2950); screen rows at x -340 beside Tier 1 (`Home and chat sessions` y 5260, `Chat` 6160, `Models` 7060, `Servers` 7960, `Dialogs` 8860); `Light` (40, 9600) and `Dark` (480, 9600) above the Tier 2 grid. The Tier 1 area has no Light/Dark header (its columns are not light/dark pure) and the Tier 2 screen rows are not labelled.

## Phase 3 results (2026-11-07)

Built from clean into `design/out/alpaca.fig` (committed as a snapshot; the scripts are the source of truth).

- Audit: 70 boards, 0 failures. `file-check`: 0 failures. `parity.py`: 0 mismatches. `./scripts/verify.sh`: exit 0 (15 packages, analyze clean, all tests pass).
- Dark clones: all 17 compared side by side with the Penpot dark baselines. One real defect found and fixed: `Chat (empty) (Dark)` lost its swapped icon on save (now rebuilt like the other Empty state clones).
- Tokens export: `openpencil tokens design/out/alpaca.fig --format dtcg --out design/out/tokens` wrote Border, Color (`Light` and `Dark` files), Radius, Spacing, Typography and a resolver; `--json` reports `issues: []`.
- Lint (report only) before the contrast fixes: 82 `color-contrast` errors and 14 `touch-target-size`, 456 strict warnings (299 `no-default-names`, 110 `effect-style-required`, 18 `no-detached-instances`, 14 `touch-target-size`, 12 `pixel-perfect`, 2 `prefer-auto-layout`, 1 `consistent-radius`); 61 of the contrast hits were specimen labels. Current results: "Contrast and touch-target fixes" below.
- `openpencil analyze` runs (colors, typography, spacing) give usage histograms only.
- WP3.4 font check: with `alpaca.fig` open in OpenPencil.app 0.16.0, `openpencil tool call get_font_status` (no FILE, so it targets the running app) reports `faithful: true`, `issues: []`: Figtree Regular, Medium and Bold and Geist Mono Regular, all `available` from `google`, none substituted.
- Emoji confirmed blank in the desktop app too (user screenshot of the Message set, Thinking variant: empty line between `Thought process` and the reply). Kept as built: `message_bubble.dart:66` renders `'🛠 ${call.name}'`, so the design matches the code; the gap is an OpenPencil renderer limit.
- Gate G3 (contact sheet review): accepted by the user on 2026-11-07.

## Contrast and touch-target fixes (2026-11-07)

Flutter palette (`shared/ui_kit`): light `textTertiary` `#7C7C7C` to `#6B6B6B`, dark `onPrimary` `#FFFFFF` to `#1A120D`, dark `textTertiary` `#A69686` to `#B8A898`; the input theme hint is `textSecondary` in light and `textTertiary` in dark ("Hints in Flutter" below); the Thought process toggle is at least 44 px tall. `design/ref/tokens.json` follows (parity: 0 mismatches). `shared/ui_kit/test/contrast_test.dart` asserts the AA pairs.

In the design file:
- Text Field mirrors the Flutter input theme: fill `surfaceContainerHighest`, placeholder `textSecondary` in light and `textTertiary` in dark (a per-instance fill override on the `Components (Dark)` copy; the audit passing its override entry shows the binding survived save and reload). Search Bar placeholder binds `textSecondary` (it sits on `surfaceVariant`, where `textTertiary` is 4.08:1 light and 4.13:1 dark).
- Server card `actions` and Model card (`Loaded=Yes`) `actions` are 48 px hit areas; the Banner close glyph sits in a 48x48 `Close button` frame. Visuals are unchanged except the Banner reflow above.
- `design/verify/overrides.json` lists the deliberate deviations from the Penpot dumps so the audit still fails on anything else: six binding overrides (`overrides`: the Text Field fill and placeholder and the Search Bar placeholder, light and dark copies) and seven transparent hit-area wrapper frames (`hitWrappers`) the audit looks through. Exact path matches only; an entry that matches nothing fails the audit; both have negative tests (the wrapper case covers an unused entry only).
- Lint after (`--json`; accessibility preset): 7 findings, all `touch-target-size`, 0 `color-contrast` (before: 82 and 14). Remaining: `Icon/close` (24x24 library glyph), `Chip` x4 (54x24, `_ActiveChip` is not interactive), and the two `Icon button filled` specimens on `Components (Dark)` (40x40; in Flutter they get a 48 px hit area). Strict preset: 449 warnings (299 `no-default-names`, 110 `effect-style-required`, 18 `no-detached-instances`, 12 `pixel-perfect`, 7 `touch-target-size`, 2 `prefer-auto-layout`, 1 `consistent-radius`).
- Rule, not a fix: dark `textTertiary` is not used on `surfaceContainer` (4.21:1); nothing in the app or the design uses that pair (`DESIGN_SYSTEM.md` section 9.1).
- Hints in Flutter: every input is filled `surfaceContainerHighest`, so the theme hint is `textSecondary` in light (`textTertiary` is 3.74:1 there, `textSecondary` 6.22:1) and `textTertiary` in dark (6.03:1); `shared/ui_kit/test/contrast_test.dart` asserts the token and the 4.5:1 ratio. The design `Text Field` now mirrors this. `Search Bar` (fill `surfaceVariant`), `Search field`, `Chat input` and `Pull bar` fields are not mirrored: they keep their Penpot fills with a stroke and a placeholder that passes AA on its own background. On the new Text Field fill `color/border` is only 1.09:1 (light) and 1.46:1 (dark) against it; Flutter draws the enabled border with the scheme `outline`, which was not compared.
- Determinism: `99-normalize.js` re-assigns every text node's characters with all fonts loaded, because a text node keeps the size it was last measured at and a fresh eval process measures with fallback fonts until fonts load. `design/verify/determinism.sh SCRATCH_DIR` proves two fresh builds have identical geometry and a second `all` changes nothing (`run-verify.sh geometry FILE` dumps node geometry). Prose sizes elsewhere in this file were measured before that fix and can be a pixel or two off.

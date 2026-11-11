---
title: "feat: migrate the Flutter UI to the alpaca.fig designs"
type: feat
date: 2026-11-09
status: in progress (Steps P to 4 merged; Step 5 built, awaiting G1 sign-off)
---

# Migrate the Flutter UI to the alpaca.fig designs

## Progress

| Step | State | Where |
|------|-------|-------|
| P | Done 2026-11-09 | `9ee9c5f`, merged in `535c3b0` |
| 0 | Done 2026-11-10 | `eefeabf` and `d4ad404`, merged in `fb192cc` |
| 1 | Done 2026-11-10 | `462b540`, `49f672a` and `8efdeef`, merged in `2ae29da` |
| 1a | Done 2026-11-10 | `3e27228`, merged in `a27e5d0` |
| 2 | Done 2026-11-10 | `2858d51`, merged in `15c352f` |
| 3a (models) | Done 2026-11-10 | `4eff947`, merged in `819ffd5` |
| 3b (servers) | Done 2026-11-11 | `99486e5`, merged in `c335fa0` |
| 3c (navigation) | Done 2026-11-11 | `52efa4b`, merged in `4e650d9` |
| 4 (discovery) | Done 2026-11-11 | `a3bcb48`, merged in `6e27124` |
| 5 | Built on `feat/design-step5-polish`; awaiting G1 sign-off | Review sheet: `docs/alignment/2026-11-11-design-migration-g1-review.md` |

Step 0 differs from its text below in three ways:

- **Clock.** The user chose `package:clock` over anchoring each run's timestamps to the moment the run started. `chat_domain` (`Message`, `ChatSession.addMessage`), `ChatBloc`, `relativeTime` and `ModelsBloc` read `clock.now()`. The harness runs every scene in `withClock(Clock.fixed(DateTime(2026, 11, 9, 12)))`, and two runs give byte-identical PNGs. The data layer (`chat_data`, `servers_data`) still calls `DateTime.now()`, because no scene runs it. Under `testWidgets`, `clock` is FakeAsync's clock. It starts at the real time when the test begins and then moves with fake time, so it does not track `DateTime.now()`: it is slightly behind before any timed pump, and can run ahead after `pump(duration)` or `pumpAndSettle`. A widget test that builds timestamps for display must use `clock.now()` too. With `DateTime.now()`, a session updated "2 days ago" rendered as "1d ago".
- **Wide scenes.** The two 1024 px scenes are light only: `chat-wide-light.png` and `servers-wide-light.png`.
- **Export.** `design/verify/export-screens.sh` exits non-zero when:
  - a board has no matching harness scene;
  - two boards map to the same scene;
  - it writes any number of crops other than 34.

How to compare a screen with its board:

1. Run the harness: `flutter test --tags screenshots --run-skipped --update-goldens test/screenshots` from `apps/alpaca_app`. In this environment, a hook blocks that command in Bash, so run it through the very_good_cli MCP `test` tool with the same options (see `docs/alignment/2026-11-10-handoff-design-migration.md`). It writes 36 PNGs to `test/screenshots/out/` (gitignored) in about 4 seconds. The harness also reads a `SCENES=chat,servers` environment variable to run some scenes only, but the MCP tool cannot set environment variables, so run all of them.
2. From the repo root: `design/verify/export-screens.sh OUT_DIR`. It writes `<scene>-<light|dark>.png` at 2x.
3. Put each pair side by side, for example `out/servers-light.png` and `OUT_DIR/servers-light.png`.

Step 3b leftovers for Step 5: the server card's info column is about 160 dp at 390 px against about 210 dp on the board, because three 48 dp targets take 144 dp where the design's 20 px icons take about 76 dp. The Active chip therefore wraps under the name and long URLs and status lines ellipsize or wrap. This is the accepted cost of D3. To close it, tighten the icon gaps or move refresh into the menu. Also open: the tap-target test runs under the default theme, not `AppTheme`; the spinner inset `14` and `_ActiveChip` literals are not tokens; the colour test does not assert the `more_vert` colour.

Open advisories from the Step 0 review: the harness imports the feature packages' `test/support` fakes through relative paths, and the 549-line file has no section grouping.

## Goal

The Flutter app's 17 screens, in light and dark mode, must match the boards on the `Screens (Light)` and `Screens (Dark)` pages of `design/out/alpaca.fig` at the 390x844 board size. The design file is the spec, and the Flutter code changes to match it. The design file changes only in Step 1a, which applies user decisions D1 and D3, so that it stays the spec. OpenPencil is the only design source of truth. Step P removes Penpot from the checks and the docs.

## Evidence (gathered 2026-11-09)

- **Design side.** I exported both screen pages at 2x with `openpencil export --page ... -s 2`. I then cropped each board using the frame x/y from `openpencil tree --page ... --json`. `--node <id>` is not reliable, because node ids repeat across pages (`0:246` exported a chip instead of `Home`).
- **Flutter side.** A throwaway widget test pumped every screen and dialog at 390x844, DPR 1, in light and dark. It used the bundled Figtree and GeistMono, MaterialIcons, Roboto, and the in-memory fakes from each feature's `test/support/`. It did not contact a live server. The worker reported "00:04 +34: All tests passed!"; I did not rerun it, but I viewed the PNGs it wrote. The file is `apps/alpaca_app/test/screenshots/screenshots_test.dart` in the uncommitted worktree `.claude/worktrees/agent-ae4adff968f3a0fe7`.
  - The worker that made these renders noted three limits. The test pumps screens without the router. It cannot reach a few real states (for example, servers empty), so it overrides them. The `servers-discovered` scene pumps `ServerDiscoveryView` alone, so it does not show how the view lays out inside the Servers screen.
- **What is already aligned.** `python3 -I design/verify/parity.py`, rerun on 2026-11-09, ends with `mismatches: 0` between `design/ref/tokens.json` and the Dart constants. Colour values, the type scale, spacing and radii already agree. The gap is in which token each widget uses, in layout, and in a few real bugs.
- **Shadow caveat.** Under `flutter test`, the automated binding sets `debugDisableShadows` to true (`flutter_test/lib/src/binding.dart`, the `disableShadows => true` override). With that flag on, every elevation draws as a black hairline. The black card outlines and the black FAB ring in the renders are therefore test artefacts.
  - To see real shadows, the harness must set the flag to false.
  - It must restore the flag in a `try/finally` inside the test body, after the last pump and golden capture. The binding checks the flag in `_verifyInvariants` as soon as the test body returns (`binding.dart:1953-2011`, "painting debug variable was changed by the test"). That check runs before any `addTearDown` callback (`widget_tester.dart:183-184`), so a teardown restore is too late.

## Gap inventory

The design spec column cites the token bindings in `design/build/*.js`. Builders read those scripts as the exact spec.

### Theme-wide (owner: `shared/ui_kit/lib/src/theme/app_theme.dart`)

| # | Gap | Design spec | Flutter today |
|---|-----|-------------|---------------|
| T1 | Page background | Body is `color/background` (`#FAFAFA` light, `#0B1117` dark). The app bar is `color/surface`, so they are two distinct bands. | `scaffoldBackgroundColor` is not set (`app_theme.dart:51-77`). The body is `colorScheme.surface`, the same colour as the app bar. |
| T2 | Card | `Card`: fill `color/surface`, `radius/md`, padding `spacing/lg`, shadow `elevation/level1` (`32-cards-bars.js:2,8-19`). | `surfaceContainerLowest` (white), elevation 1, `surfaceTintColor: primary` (`app_theme.dart:268-275`). |
| T3 | Outline colours | Strokes bind `color/border`. | `outline` and `outlineVariant` are not passed to `ColorScheme.fromSeed` (`app_theme.dart:24-49, 82-107`), so seed-generated colours draw every `OutlineInputBorder`, the `OutlinedButton` side, disabled borders and every `Divider`. Setting `outlineVariant` also changes all dividers app-wide. That is intended, but review it. |
| T5 | Extended FAB | `FAB`: `radius/full` pill, HUG width, `spacing/lg`/`spacing/md` padding, `elevation/level3`, icon plus `labelLarge` label (`31-controls.js:434-447`). | The theme's `shape: CircleBorder()` (`app_theme.dart:324`) also applies to `FloatingActionButton.extended`, so "New chat" and "Add server" spill out of a 56 px circle. **This is a real bug.** |
| T6 | Secondary button | `Button` Secondary: `secondaryContainer` fill, `color/border` stroke, `onSecondaryContainer` label (`31-controls.js:6`). | Discover Servers is an `ElevatedButton.icon` (`server_discovery_screen.dart:60`). The dialog Test button is `OutlinedButton.icon` (`server_edit_dialog.dart:253`). Flutter has no separate theme slot for tonal buttons: `FilledButton.themeStyleOf` returns `filledButtonTheme.style` for both variants (`flutter/lib/src/material/filled_button.dart:469-471`), and the theme sets `backgroundColor: primary` (`app_theme.dart:353`). A tonal theme therefore cannot be added without restyling the primary buttons. The discovered-server Add button is Primary in the design (`32-cards-bars.js:410`). It is an `ElevatedButton` (`server_discovery_screen.dart:122`), which the theme already fills with the primary colour (`app_theme.dart:335`), so leave it unchanged. |
| T7 | Back navigation | Every screen except Home has a back arrow (`APP_BAR_KINDS`, `32-cards-bars.js:432-436`). | The routes in `apps/alpaca_app/lib/src/router.dart:30-102` are flat siblings, and all navigation uses `.go()`, so `AppBar` never adds a back button. See D2. |
| T8 | Dead code | None. | `ChatTheme` and `AppThemeExtensions` (`app_theme.dart:584-623`) are not a `ThemeExtension` and nothing references them. Their values contradict the design. Delete them. |

### Screen fields (owner: each feature package; per-widget, not theme-level)

| # | Gap |
|---|-----|
| F1 | These fields have a `color/border` stroke, `radius/sm2`, and **no fill**, so they sit transparent on the background: Pull bar (`32-cards-bars.js:185-192`), Chat input (`:488-495`), Search field (`31-controls.js:279-304`) and the Proxy editor (`32-cards-bars.js:513-533`, which nests the `Field` component, `31-controls.js:164-173`). The Flutter fields are `chat_input.dart:58` and `model_pull_bar.dart:48`, plus the search field at `models_view.dart:56-63` (all under `features/*/*_presentation/lib/src/`) and `apps/alpaca_app/lib/src/views/web_proxy_editor.dart:69`. Flutter fills them with the theme's `surfaceContainerHighest`, which is tan, and draws a 2 px primary border when focused. Only the dialog `Text Field` keeps the tan fill (`31-controls.js:218-230`). `shared/ui_kit/test/contrast_test.dart:101-120` asserts the theme-level fill against the hint, so the theme fill stays as it is. These four widgets each set `filled: false`, plus `enabledBorder` and `focusedBorder`, in their own `InputDecoration`. Setting `border` alone is not enough, because the theme's `enabledBorder` and `focusedBorder` (`app_theme.dart:425-432`) take precedence over it. Check the hint contrast on `color/background` in the same test. |

### Per screen (owner: the feature's `*_presentation` package)

| # | Screen | Gap |
|---|--------|-----|
| C1 | Chat | Bubble colours. User: `primaryContainer`/`onPrimaryContainer`. Assistant, Streaming and Thinking: fill `color/surface`, stroke `color/border`, text `textPrimary` (`33-messages-dialogs.js:9-20`). Corners already match: 16 px with a 4 px tail at bottom-right for User and bottom-left for Assistant (`radius/mdLg`, `radius/xs`), the same as `message_bubble.dart:40-45`. Flutter (`features/chat/chat_presentation/lib/src/chat/views/message_bubble.dart:24-31`) draws the assistant bubble in `surfaceContainerHighest` with no stroke and an `onSurfaceVariant` label. Position differs too: the board draws both roles left-aligned and stacked from the top, while Flutter right-aligns the user and anchors the list to the bottom (`chat_view.dart:92`, `reverse: true`). See D1. No existing test asserts bubble colour or alignment, so add one. |
| C2 | Chat | The app-bar `Model selector` (`31-controls.js:373-430`) shows the name and a caret only. Flutter (`features/chat/chat_presentation/lib/src/model_selection/views/model_selector.dart:46-48,78`) adds a size line ("1.9 GB") under the selected name, and it is wide enough to cut the title to "Proxy c…". Keep the size in the dropdown items. |
| M1 | Models | Model card (`32-cards-bars.js:326-387`): icon and title row, a `textSecondary` details line, a `textTertiary` meta line, a trailing `Load` text button and delete. The Loaded row is in the primary colour. Flutter builds this with `ListTile` (`model_card.dart:54-65`). The Loaded row is in the default colour and wraps. |
| M2 | Models (pulling) | Progress card (`32-cards-bars.js:105-170`): title, bar, percent, `Cancel`, status line. Flutter (`features/models/models_presentation/lib/src/models/views/pull_progress.dart:22-26,58-59`) already joins status, rate and ETA. The render showed only "pulling 6a0746a1ec1a" because the fake reports no speed. The status words come from the server, so they are fixture text. The layout already matches: the percent sits beside the bar (`pull_progress.dart:44-55`) and `Cancel` trails on the right (`:67`). Only token details differ: the status colour (`onSurfaceVariant` at `:61` against `textSecondary` at `32-cards-bars.js:156`), the percent style (`text/bodySmall`, `:150`), padding and gaps (`spacing/mdLg`/`spacing/md`, `spacing/xs`), and the card fill, which T2 covers. |
| S4 | Servers (discovered) | Discovered server card (`32-cards-bars.js:397-422`): an info column (host `titleMedium`, then version and latency in `bodySmall` `textSecondary`) with a Primary `Add` button, or a "Not Ollama" note. Flutter uses a `ListTile` (`server_discovery_screen.dart:117-133`). Owned by Step 4, together with the discovery layout. |
| S1 | Servers | Server card: the actions sit on the title row, as a HUG row of four 20 px icons (about 104 px) beside a FILL info column, so the text takes all the width the actions leave (`32-cards-bars.js:238-297`). Flutter keeps 48 px targets, so the actions take about 192 px and leave the text about 90 px on a 358 px card. D3 resolves this with an overflow menu, which leaves three inline targets. Flutter puts four 48 px actions in `ListTile.trailing` (`server_card.dart:45-68`). At 390 px this breaks the title mid-word ("Hom / e ser / ver"), truncates the URL, and wraps the error into a narrow column. **This is a real bug.** Existing tests depend on: a `Card` ancestor of the name, the Active chip and the check icon (`app_test.dart:439-446`, `servers_view_test.dart:174-195`); the `Icons.bolt_outlined` set-active button (`app_test.dart:430,488`); and the `System prompt` tooltip (`app_test.dart:512`). Keep all of them. |
| S2 | Servers | Discovery: the design shows a "Discover Servers" heading and a full-width Secondary button. In debug and profile builds Flutter shows "Server discovery (test mode)", because of the `kReleaseMode` gate (`server_discovery_screen.dart:17`). The release path is likely broken too: `ServerDiscoveryView` returns a `Column` with an `Expanded` list (`:53-95`). `_DiscoverySection` (`servers_view.dart:232`) places that inside a non-flex slot of the body `Column` (`:64-72`). That is unbounded height, so it throws a RenderFlex assertion. This is unconfirmed, because nothing has laid it out. Separately, the body `Column` keeps its default centre cross-axis alignment (`servers_view.dart:64`), so in debug `_DiscoverySection` sits centred at its intrinsic width: the heading is indented and the divider is short. The design's section is left-aligned and full width. Owned by Step 4, except the alignment, which Step 3 fixes with `crossAxisAlignment: stretch` or `start`. |
| H1, L1, D, E | Home, Chat sessions, the four dialogs, Banner, Empty state | These match the design in structure. They differ only through T1-T6 and F1. Check them after Step 1. Open a fix only for gaps that remain. |

### Do not port (design-side artefacts; today in `design/README.md` "Accepted visual differences" and "Known gaps", which Step P moves to "Renderer limits")

- Label offsets of 4 to 8 px from the headless renderer.
- Instances resized on the boards: the 88 px Pull bar, the 320 px Message, the 140 px Model selector.
- The emoji tool-call row, which renders blank in the design.
- Dark boards with light shadows. Flutter keeps `darkElevation1`-`3`.
- The `Models` board, which mixes Ollama (Pull bar) and LM Studio (Loaded row, Load) states. Flutter shows only what `ModelCapabilities` allows.
- Fixture text.
- The duplicate "Discover Servers" heading plus button. It is in both the design and the code (`servers_view.dart:235-237`, `server_discovery_screen.dart:62`). Keep it as designed. Changing it is a design edit, which is out of scope here.

## Decisions

Decided in this plan (the user can override):

- **No committed goldens.** There is no CI (`.github/workflows` does not exist), so goldens would have no gate. Every visual change would also need an `--update-goldens` merge, which you cannot resolve by hand. The harness is committed but skipped by default (see Step 0), and its PNGs are gitignored.
- **Discovery fix is its own step (Step 4).** It is a layout and behaviour fix, not styling. It is optional for the visual migration.
- **The steps run in sequence, not in parallel.** One developer reviews every PR, so parallel PRs save no review effort. All scenes also live in one harness file.

Decided by the user (2026-11-09):

- **D1: user messages on the right, in the design and in Flutter.**
  - The design's chat screens right-align the `Message` `Role=User` instance (Step 1a), and Flutter keeps its right-aligned user bubble (Step 2).
  - The corners already point each bubble's tail to its side.
  - The colour, stroke and text tokens follow C1.
  - Flutter keeps the bottom-anchored list (`reverse: true`). A static board cannot show scrolling, so the board is not changed for anchoring.
- **D2: nested routes, so the back arrow is automatic** (Step 3).
- **D3: overflow menu on the server card.**
  - Refresh and edit stay inline as 48 px targets.
  - System prompt and delete move into a `more_vert` (⋮) menu.
  - The design's `Server card` changes to match (Step 1a); the `ic_more_vert` icon already exists in `design/ref/icons.json`.
  - The `System prompt` tooltip test (`app_test.dart:512`) changes to open the menu and tap the item.
  - The model card keeps both of its actions inline, because two 48 px targets fit.

## Steps

Every step is one PR. To finish a step:

- `./scripts/verify.sh` exits 0 and its output is shown. Analyze must report no issues at any level.
- The step's own check passes.
- The harness is rerun, and the changed scenes are put side by side with their boards in the PR description.

Workers never contact a real model server: not bigmac.local, not LAN hosts, not localhost model ports, and not even a read-only GET. Every worker brief must say so, and every scene uses the in-memory fakes.

### Step 0: Comparison harness

- Commit the throwaway test as `apps/alpaca_app/test/screenshots/screenshots_test.dart` with these changes:
  - Tag it `@Tags(['screenshots'])`. In `apps/alpaca_app/dart_test.yaml`, set `tags: {screenshots: {skip: "opt-in: --run-skipped"}}`, so `verify.sh` skips it.
  - Set `debugDisableShadows = false`, and restore it in a `try/finally` inside the test body. Do not restore it in `addTearDown` (see Evidence).
  - Pin the clock.
  - Write PNGs to a gitignored `test/screenshots/out/`, with `matchesGoldenFile` plus `--update-goldens`.
  - Run it with `flutter test --tags screenshots --run-skipped --update-goldens test/screenshots`. `--tags` alone does not override a `skip`, so `--run-skipped` is required.
- Add `design/verify/export-screens.sh OUT_DIR`. It exports both screen pages at 2x and crops each board with `sips`, using the tree's frame coordinates. It writes names that match the harness names (`chat-light.png` and `chat-dark.png`, and so on).
- **Check:**
  - The opt-in run writes 36 PNGs: 34 board scenes plus the two 1024 px scenes from Risks. The shadows in them render as soft shadows, not hairlines.
  - `export-screens.sh` writes 34 crops.
  - `verify.sh` still passes and does not run the harness.

### Step 1: Theme foundation (`shared/ui_kit`)

- First, use grep to list every use of `outline`, `outlineVariant`, `Card`, `OutlinedButton`, `ElevatedButton` and `surfaceContainerHighest` in `features/` and `apps/`. Put that list in the PR.
- Fix T1, T2, T3 and T5 in `app_theme.dart`.
- For T6, add a public `AppButtonStyles.secondary(ColorScheme)` to `ui_kit`. It returns `FilledButton.styleFrom(backgroundColor: secondaryContainer, foregroundColor: onSecondaryContainer, side: BorderSide(color: outline))`, with `outline` set to `border` per T3. Only Discover Servers and Test switch to `FilledButton(style: AppButtonStyles.secondary(...))`, or to `FilledButton.icon`. A tonal theme is not an option, because it would restyle the primary buttons (see T6).
- Delete the dead code from T8.
- **Check:**
  - `contrast_test.dart` gets assertions for the new pairs: `textPrimary` and `textSecondary` on `background`, in light and dark.
  - A widget test asserts that an extended FAB's label fits inside its shape (T5).
  - The harness is rerun.
  - Any AA failure stops the step. Do not trade contrast for fidelity.

### Step P: Remove Penpot as a source of truth (`design/`, `docs/design-system/`)

User ruling, 2026-11-09: Penpot is not a valid design tool, and OpenPencil is the only source of truth. Today the audit still treats the Penpot dumps as the expected state of every board, so the work below is required, not cleanup. This step comes before Step 1a, so that Step 1a's design edits never meet a Penpot comparison.

- **Rewrite the audit (`design/verify/audit.js`) so that it needs no dumps.**
  - Keep the rules that stand on their own, and run them on every board in the file, not only the boards that have a dump:
    - `checkAllLiterals`: every fill, stroke, stroke weight, text style field, padding, gap and corner radius is bound to a variable.
    - Every visible effect is a drop shadow.
    - The placeholder-name scan.
  - Replace the rules that need the dumps with checks against the file itself:
    - **Dark mode.** Every board whose name ends in ` (Dark)` has an explicit `Dark` mode on its root (`hasDarkMode`). Today this check only runs when a dump token starts with `colorDark.`.
    - **Shadows.** Every drop shadow equals one entry of the `elevation/*` table in `tokens.json`. Today it is compared to the dump's shadow token.
    - **Board inventory.** A small expected list of board names in `design/verify/boards.json`, written from the current file. It replaces `DUMPS` as the "missing board" check.
  - Delete the comparison against the dumps: `walkMatched`, `checkDumpTokens`, `compareStats`, `dumpStats`, the `overrides` and `hitWrappers` handling, `--dumps` and `--overrides` in `run-verify.sh`, and the `DUMPS` injection.
  - The expected token on each node (for example "this fill is `surface`") is no longer checked by the audit. The build scripts are now the only statement of which token a node uses. They are code reviewed, and Step 0's screenshots show the result. That is the trade-off of this ruling.
- **Delete** these files:
  - `design/ref/boards/` (71 dump files, 2.4 MB)
  - `design/ref/PROGRESS.md` (the Penpot extraction log)
  - `design/verify/overrides.json`
  - the dump-based fixtures (`fixtures/dumps.json` and `fixtures/overrides-*.json`)
  - `docs/design-system/PENPOT_IMPLEMENTATION.md`
  - the local, gitignored `design/baseline/` folder of Penpot PNG exports, and its `.gitignore` line
- **Regenerate the negative tests** (`fixtures/gen.js`, `make-fixtures.sh`, `run-negative-tests.sh`). Each new rule needs a fixture that must fail:
  - a literal fill
  - a `(Dark)` board without `Dark` mode
  - an off-table shadow
  - a missing board
  - a placeholder name
  `clean.fig` must still pass.
- **Rewrite the docs** so that none of them presents Penpot as the reference:
  - `design/README.md`: remove "Accepted visual differences" (every item compares against Penpot). Move the items that are OpenPencil renderer limits into a "Renderer limits" section: emoji runs, text measurement, label widths about 8 px wider. Keep "Known gaps" without the Penpot comparisons.
  - `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`: the inputs line, the `audit` row, the overrides paragraph and the icon note.
  - `DESIGN_SYSTEM.md:128,820-822,934,1069`: delete the historical Penpot token tree and structure outline, and the archived-file notes.
  - `IMPLEMENTATION_SUMMARY.md:8,40,285`.
  - `shared/ui_kit/README.md:224`.
  - The two code comments in `design/build/31-controls.js:14` and `32-cards-bars.js:223`.
- **Leave alone:** the dated records in `docs/alignment/`, such as `2026-11-07-chore-openpencil-migration.md`. They log what happened and are not a reference for anything.
- **Check:**
  - `git grep -i penpot` matches only `docs/alignment/`.
  - `design/build/run.sh design/out/alpaca.fig fresh`, then `all`, and the rebuilt `.fig` has no geometry diff against the committed one (`run-verify.sh geometry`). This proves the step changed checks and docs, not the design.
  - `run-verify.sh audit` reports 0 failures, and its counts show it audited every board in the file.
  - `fixtures/run-negative-tests.sh` passes, with every new rule failing on its fixture.
  - `file-check` and `parity.py` stay clean.

### Step 1a: Design update for D1 and D3 (`design/build/`), after Step P

This step changes the design file through its build scripts, never by hand (see `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`). It is independent of Step 1 and can land before or after it.

- **D1, right-aligned user message.**
  - `messageInstance` (`design/build/40-screens.js:132-139`) places every message in the `Messages` region (`:144-147`). The `User` instance must sit at the right edge.
  - Find out first whether stable 0.16.0 supports per-child alignment in an auto-layout frame. If it does not, wrap the user instance in a FILL-width row with `MAX` main-axis alignment.
  - Record the API finding in `design/SPIKES.md`.
  - The same placement must reach the dark clone through `50-dark-and-labels.js`. Check that the clone keeps it after save, because the README records several overrides that a clone loses.
- **D3, server card actions.** In `Server card` (`design/build/32-cards-bars.js:288-297`), change the action row from `['refresh', 'chat_outlined', 'edit_outlined', 'delete_outline']` to `['refresh', 'edit_outlined', 'more_vert']`. Keep the row at `TOUCH_TARGET` height. The screens instance this component, so `Servers` and `Servers (Dark)` follow.
- **Audit.** Step P makes the audit dump-free, so these edits need no exception entries. Every new node must still pass the binding rules: a wrapper row binds its padding and gap, or has none.
- **Docs.** Record both changes, with the user decision and the date, in a "Design changes" section of `design/README.md`.
- **Check:**
  - `design/build/run.sh design/out/alpaca.fig fresh`, then `all`.
  - `run-verify.sh file-check` and `run-verify.sh audit` report no failures.
  - `parity.py` reports `mismatches: 0`.
  - `fixtures/run-negative-tests.sh` passes.
  - `determinism.sh` shows no geometry diff between two fresh builds.
  - The `Chat`, `Chat (Dark)`, `Servers` and `Servers (Dark)` boards are exported and viewed.

### Step 2: Chat (`features/chat/chat_presentation`), after D1

- C1: bubble tokens. Keep the right-aligned user bubble (D1).
- C2: compact app-bar model selector.
- F1: Chat input.
- **Check:** a new widget test asserts the bubble colours and alignment. The harness scenes cover chat, chat-empty, chat-no-models and the sessions states.

### Step 3: Models, servers and navigation

- M1: model card layout.
- F1: Pull bar and Search field.
- M2: progress card token details (status colour, percent style, padding). Leave the structure alone.
- S1: server card layout. Refresh and edit are inline, and system prompt and delete go in a ⋮ `PopupMenuButton` (D3). Update the `System prompt` test at `app_test.dart:512` to use the menu. Keep the test anchors listed under S1.
- S2 alignment: the body `Column` in `servers_view.dart:64` stretches its children.
- F1: Proxy field (`apps/alpaca_app/lib/src/views/web_proxy_editor.dart`).
- Navigation (D2, nested routes):
  - Give child routes a `parent` in their `@Route(...)` annotations so that `simple_routes` generates relative child paths. `simple_routes` adds a leading slash unless the class is a `ChildRoute`, and `go_router` child routes need relative paths.
  - Make `ChatSession` a child of `Chat`, with path `:sessionId`.
  - Run `dart run build_runner build`. This step is required, not optional.
  - Parent screens stay mounted offstage, so a session open also keeps `ChatSessionsScreen`'s bloc alive. Accept that.
  - Recheck `app_test.dart:482-499` and `:434`, which rely on offstage finders.
- **Check:**
  - A tap-target test (`meetsGuideline(androidTapTargetGuideline)`) on the model and server cards. No such test exists today, so this one is new.
  - Server card names do not break mid-word at 390 px. Assert this with a widget test that has a long name.
  - An `app_test.dart` case drives the real router and confirms a `BackButton` on Chat, the session, Models and Servers. The harness has no router, so the back arrow is checked here and not in the harness.

### Step 4: Discovery fix (optional; S2, S4)

- S4: rebuild the discovered server card as the design's info column, keeping the Primary `Add` button.

- Reshape `ServerDiscoveryView` so that it does not need bounded height inside `_DiscoverySection`. Use a shrink-wrapped list, or move the results into the main list.
- Remove the `kReleaseMode` gate. Inject the discovery source so that tests use a fake. Discovery must never scan the network in tests.
- **Check:** a test that mounts `ServersScreen` with discovery enabled and a fake source, with no layout exceptions. This test fails on today's code once the gate is removed.

### Step 5: Final pass and docs

- Rerun the harness and the design export.
- Review all 34 pairs, light and dark. This is the one user visual gate, G1.
- Fix any remaining gaps in H1, L1, D or E, or record each one as accepted.
- Update the "Hints in Flutter" section of `design/README.md` (F1 changes which fields mirror the `Text Field`).
- Update the Flutter mapping in `DESIGN_SYSTEM.md`.
- Remove the `ChatTheme` section from `docs/design-system/IMPLEMENTATION_SUMMARY.md:103-104` (T8 deletes the class).
- Update the features table in `AGENTS.md`.
- **Check:** each of the 34 pairs is marked "matches" or "accepted: reason" in the PR. The user signs off G1.

## Risks

- **Width coverage (accepted risk).** The boards are 390 px wide, so the harness is 390 px only. The app also runs on web and tablet widths, where `MessageBubble` caps at 560 px. Add one 1024 px scene each for chat and servers in Step 0. Do not design wide layouts; the boards have none.
- **No incremental rollout.** The theme change in Step 1 reskins the whole app at once. To roll back, revert the PR.
- **Theme leakage.** The 17 boards do not cover snackbars, tooltips, menus or dividers. The grep inventory in Step 1 and the PR diff review are the only safeguards.
- **Dark contrast.** T1 puts dark `surface` cards (`#1A120D`) on a `#0B1117` background. Step 1's contrast assertions cover text on both colours. Card-on-background separation is judged visually at G1.
- **Flutter upgrades.** The fonts are bundled, so drift is small. A Flutter version bump still needs a harness rerun.

## Stress test record (2026-11-09)

The plan was reviewed by an operator agent (the user's time and attention) and an adversary agent (failure modes, fact checks). This section records what changed as a result.

**Cut, from the operator review:**
- Committed goldens.
- The baseline gate G0.
- Per-step contact-sheet reviews. There is now one gate, G1.
- Parallel builders.
- The separate dialogs step, now folded into Step 5.
- Asking the user about committed goldens and the discovery gate. The plan now decides both itself (see Decisions).

**Fixed, from the adversary review (show-stoppers):**
- Removing the discovery gate would lay out an `Expanded` list under unbounded height. Discovery is now its own Step 4, with a layout fix and a test that mounts the full screen.
- Nested routes need `parent` annotations and a regenerated route file. Step 3 now says so.
- The harness has no router, so it cannot show back arrows. The back-arrow check now lives in `app_test.dart`.

**Fixed, from the adversary review (other findings):**
- The `debugDisableShadows` flag must be restored before the binding checks it. A teardown is too late, so it is restored in a `try/finally` inside the test body (see Evidence).
- The theme-level fill is asserted by `contrast_test.dart`, so field changes (F1) are made per widget.
- `ChatTheme` is dead code (T8).
- No tap-target test exists today, so the plan now adds one.
- Steps 2 (navigation) and 5 (servers) of the earlier draft both edited `router.dart`, so they could collide. Navigation and servers are now one step.

**Accepted risks:**
- Coverage is limited to the 390 px boards, plus one wide scene each for chat and servers.
- A theme change is reverted only by reverting its PR.

**Fixed, from the grade review:**
- Bubble corners already match the design, so they were removed from C1 and D1.
- Chat anchoring was added to D1.
- A tonal button theme is impossible, so the plan uses a style helper instead.
- The plan's citations were corrected.
- The discovery section's alignment was added.
- Parity was rerun.

# Alpaca design system (OpenPencil)

`design/out/alpaca.fig` is the project's design file and the only design source of truth (user ruling, 2026-11-07). The `design/build/*.js` scripts build it and are the exact statement of which token each node uses; `design/out/alpaca.fig` is a committed snapshot of their output.

Build and verify tooling: `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`. Spike results: `SPIKES.md`. Migration plan: `docs/alignment/2026-11-07-chore-openpencil-migration.md`.

## Pinned versions

| Tool | Version | Checked |
|------|---------|---------|
| `@open-pencil/cli` | 0.16.0 | installed globally 2026-11-07 |
| `@open-pencil/mcp` / `openpencil-mcp` | 0.16.0 | installed |
| Desktop app | OpenPencil.app 0.16.0, bundle id `net.dannote.open-pencil` (upstream author; matches CLI version) | checked 2026-11-07 |

## Verification

- `design/verify/run-verify.sh file-check FILE` compares the variables with `design/ref/tokens.json`.
- `design/verify/run-verify.sh audit FILE` runs on every top-level board and needs no reference data except `design/ref/tokens.json` and `design/verify/boards.json`:
  - every fill, stroke, stroke weight, text style field, padding, gap and corner radius is bound to a variable;
  - every visible effect is a drop shadow, and each node's shadow stack equals one `elevation/*` entry of `tokens.json`;
  - every board whose name ends in ` (Dark)` has an explicit `Dark` mode on its root;
  - no node keeps a default name (`Frame`, `Rectangle`, `div 3`, ...);
  - every board named in `boards.json` exists (the inventory; add a name there when a board is added on purpose).
- `python3 -I design/verify/parity.py` compares `tokens.json` with the Dart constants.
- `design/verify/fixtures/run-negative-tests.sh` proves each rule fails on a fixture built to break it (`make-fixtures.sh` regenerates them).
- `design/verify/determinism.sh SCRATCH_DIR` proves two fresh builds have identical geometry and a second `all` changes nothing (`run-verify.sh geometry FILE` dumps node geometry).

The audit does not check which token a node uses, only that it uses one. That is reviewed in the build scripts.

## Renderer limits

- Emoji: the headless renderer and the desktop app draw any text run that contains an emoji as blank. Message Thinking keeps `U+1F6E0 fetch_url` as in the Flutter code (`message_bubble.dart` renders `'🛠 ${call.name}'`), so the exported PNG shows an empty line there; the layer, text and size are present.
- Text measurement: a text node keeps the size it was last measured at, and a fresh eval process measures with fallback fonts until fonts load. `99-normalize.js` re-assigns every text node's characters with all fonts loaded to make builds deterministic. Prose sizes in older notes can be a pixel or two off.
- Line breaking is the renderer's: Field Error helper text wraps `e.g. http://` / `localhost:11434`.
- Button labels render about 8 px wider than in Flutter, so centred labels (Discover Servers, Test) and the `Pull progress` percent and Cancel sit 4 px left of their Flutter position.

## Known gaps

- Dark shadows: dark boards use the light shadow values, and `darkElevation1`-`3` in `shared/ui_kit/lib/src/shadows/app_shadows.dart` are not built. `DESIGN_SYSTEM.md` section 5 lists the Dart values (levels 4 and 5 are the light shadows in dark mode, as `getElevation` returns).
- Accessibility: see "Contrast and touch-target fixes" below for the current lint results.
- The audit does not cover the Icon components (`20-icons.js` builds everything in `design/ref/icons.json`) beyond the shared binding rules.

## Build choices

- Data is injected, not inline: `design/build/run.sh` prepends `const TOKENS` and `const ICONS` (from `design/ref/`) to each script, because `eval` has no `require` or `fs`.
- `.gitignore` carries a negation `!design/build/` (the repo ignores `**/build/`).
- Stroke weight is a bound variable (user ruling): the prelude adds a design-only `Border` collection with `border/width` = 1 and `border/widthFocus` = 2 (the Flutter theme hard-codes 1 and 2 px outlines, so `tokens.json` has no entry); `frame()` binds `strokeWeight` to it.
- Spacing, Radius and Typography collections keep the default mode name `Mode 1`; only Color has Light and Dark.
- Component phases are split by group (`30-primitives.js`, `31-controls.js`, `32-cards-bars.js`, `33-messages-dialogs.js`).
- Pages and sections: `99-organize.js` builds seven pages with real sections (see `docs/design-system/OPENPENCIL_IMPLEMENTATION.md`, Structure). The audit and the geometry dump read boards inside sections. The `Settings` screens section sits to the right of `Home` (`beside` in `99-organize.js`): at 2x the headless PNG export aborts or returns nothing once a page area passes roughly 13 million px at 1x, so `export-screens.sh` (now 38 crops, with the scenes `settings` and `settings-web`) needs the shorter page.

## Component notes

- Spinner draws a clean 270 degree arc (dashed ellipse, 75 percent dash).
- Banner: the close glyph sits in a transparent 48x48 `Close button` frame (Flutter's dismiss is a 48x48 `IconButton`); both variants are 88 px tall. Retry is a `Button` (Tertiary) instance with a BOOLEAN `Show retry`; the Info variant has no Retry node, so hiding is only exercised on Error.
- Button Disabled uses node opacity 0.38 (not a token).
- FAB: 56 px tall (fixed height `FAB_HEIGHT`, content centred, as Material 3's extended FAB); the variant property is `Label` and the TEXT property is `Text` (renamed from `Label` to avoid the name clash).
- Model card: `Meta` text is fixed at 195 px wide (its measured natural width) so the No variant does not wrap.
- Web search editor (set of four: `Provider=Off|Exa|Brave, Field State=Default` and `Provider=Exa, Field State=Error`; `Segmented search` is the Off / Exa / Brave twin of `Segmented backend`): the body of the native `Settings` screen, mirroring `apps/alpaca_app/lib/src/views/web_search_editor.dart`. Padding 16/8/16/16, 12 gap, `Web search` label (`labelLarge`) and a FILL `Segmented search` instance in an 8-gap header, a FILL `Field` instance (masked value, helper `Get a key at exa.ai.` or `brave.com/search/api.`, error `Enter an API key to use Exa`) only when a provider is selected, then a right-aligned Primary `Save` button. `Settings` shows `Provider=Exa` directly under the app bar; the rest of the board is empty. `Settings (web)` has the same app bar (`Detail`, title `Settings`) and a `Proxy editor` instance, the web-build body. The Servers boards have no footer, so their FAB sits at the no-footer position: 56 px tall, right edge at x 374 (16 px margin), bottom edge 16 px above the screen bottom (y 772, derived from `FAB_HEIGHT` and `FAB_GAP`).
- Proxy editor, and the Dialogs' nested `Field` and `Segmented backend` instances, are FILL width (266 and 310 px).
- `Show chip` (Server card) and `Show retry` (Banner) BOOLEAN properties exist only on the variants that have the part.
- Text inside nested instances (Button, Chip, Status line, Field labels) is set with `instanceTextProp`; stable 0.16.0 cannot expose a nested instance's TEXT property on the parent.
- Pull progress bar is a fixed 80 px node (width cannot bind to a component property); screens resize it.
- Dialogs are four components on a script-local shell helper, not one slot-based `Dialog` (slot filling works on stable: SPIKES S13).
- Message `Streaming` has no Message text layer; the Spinner row replaces it.
- Message `Stopped` (issue #17) is an assistant bubble with a `Stopped label` line (`labelSmall`, `color/textSecondary`) under the reply, for a reply the user stopped. It is also a row on `Components (Dark)`; no screen board uses it yet.
- Foundations boards (`35-foundations.js`, `36-foundations-tier2.js`): every text binds a `text/*` token (title `headlineLarge`, group headings `titleMedium`, swatch names, hex values and spec captions `labelSmall`, intro line `bodySmall`); the swatch gap is `spacing/xs`. Spacing bars bind `width` to the spacing variable they show; `spacing.none` has no bar. The elevation cards (white = `surfaceContainerLowest`) use the literal shadow table; their frames do not clip so the shadows show. `Colors (Dark)` is a `clone()` of `Colors` with explicit `Dark`; its title, hex texts and heading and name text colours are rewritten (hex from `TOKENS.color.dark`, headings `textPrimary`, names `textSecondary`).
- Screens (`40-screens.js`, `41-screens-tier2.js`): the scrim binds `color/textPrimary` at 0.45 opacity. `Message` instances are resized to 320 px (the component is 480) and `Model selector` to 140 px (component 240); the `Pull bar` instance is 88 px tall because the Hint wraps in the headless renderer. On `Models`, the third card's `Meta` text is widened to 199 px on the instance. The Empty state icon is swapped per screen (`dns_outlined`, `chat_bubble_outline`). The disabled send button on `Chat (no models)` is the `Disabled` variant swapped on the nested instance, with its fill and icon fill rebound by hand (a swap keeps the old override).
- Dark clones (`50-dark-and-labels.js`): every light screen has a `<name> (Dark)` twin (19 at the time, 22 since 2026-11-12) with explicit `Dark` on the clone root. Twin position is light x + 440, same y, except `Home (Dark)` at (1360, 5200): x 480 is the light `Chat sessions`. Dialog clones rebind the `scrim` fill to `color/surfaceContainerLowest` (opacity 0.45 kept) and set explicit `Dark` on the scrim node too. Overrides on nested instances are lost when a clone is saved, so some clones get fresh nested instances: `Dialog: add server (Dark)` gets a fresh `Dialog server edit` instance (a straight clone fails to write: "Ambiguous instance geometry address"); `Chat (no models) (Dark)` gets a fresh `Chat input` with the Disabled send button re-applied and a fresh `Empty state` with the `dns_outlined` icon; `Models (empty) (Dark)` and `Servers (empty) (Dark)` get a fresh `Empty state` with `dns_outlined`. Fonts are loaded for every phase by `run.sh`.
- `Components (Dark)` (`50-dark-and-labels.js`): a Dark-mode column board (`spacing/xxl` padding and gap, `color/background`) of five `row` frames holding an instance of every variant.
- Cover (`60-cover.js`): 1280 x 720, built from tokens (eyebrow, title, subtitle, five brand swatches, four facts).

## Phase 3 results (2026-11-07)

Built from clean into `design/out/alpaca.fig`.

- Tokens export: `openpencil tokens design/out/alpaca.fig --format dtcg --out design/out/tokens` wrote Border, Color (`Light` and `Dark` files), Radius, Spacing, Typography and a resolver; `--json` reports `issues: []`.
- Lint (report only) before the contrast fixes: 82 `color-contrast` errors and 14 `touch-target-size`, 456 strict warnings (299 `no-default-names`, 110 `effect-style-required`, 18 `no-detached-instances`, 14 `touch-target-size`, 12 `pixel-perfect`, 2 `prefer-auto-layout`, 1 `consistent-radius`); 61 of the contrast hits were specimen labels. Current results: "Contrast and touch-target fixes" below.
- `openpencil analyze` runs (colors, typography, spacing) give usage histograms only.
- WP3.4 font check: with `alpaca.fig` open in OpenPencil.app 0.16.0, `openpencil tool call get_font_status` (no FILE, so it targets the running app) reports `faithful: true`, `issues: []`: Figtree Regular, Medium and Bold and Geist Mono Regular, all `available` from `google`, none substituted.
- Gate G3 (contact sheet review): accepted by the user on 2026-11-07.

## Contrast and touch-target fixes (2026-11-07)

Flutter palette (`shared/ui_kit`): light `textTertiary` `#7C7C7C` to `#6B6B6B`, dark `onPrimary` `#FFFFFF` to `#1A120D`, dark `textTertiary` `#A69686` to `#B8A898`; the input theme hint is `textSecondary` in light and `textTertiary` in dark ("Hints in Flutter" below); the Thought process toggle is at least 44 px tall. `design/ref/tokens.json` follows (parity: 0 mismatches). `shared/ui_kit/test/contrast_test.dart` asserts the AA pairs.

In the design file:
- Text Field mirrors the Flutter input theme: fill `surfaceContainerHighest`, placeholder `textSecondary` in light and `textTertiary` in dark (a per-instance fill override on the `Components (Dark)` copy). Search Bar placeholder binds `textSecondary` (it sits on `surfaceVariant`, where `textTertiary` is 4.08:1 light and 4.13:1 dark).
- Server card `actions` and Model card (`Loaded=Yes`) `actions` are 48 px hit areas (transparent wrapper frames); the Banner close glyph sits in a 48x48 `Close button` frame.
- Lint after (`--json`; accessibility preset): 7 findings, all `touch-target-size`, 0 `color-contrast` (before: 82 and 14). Remaining: `Icon/close` (24x24 library glyph), `Chip` x4 (54x24, `_ActiveChip` is not interactive), and the two `Icon button filled` specimens on `Components (Dark)` (40x40; in Flutter they get a 48 px hit area). Strict preset: 449 warnings (299 `no-default-names`, 110 `effect-style-required`, 18 `no-detached-instances`, 12 `pixel-perfect`, 7 `touch-target-size`, 2 `prefer-auto-layout`, 1 `consistent-radius`).
- Rule, not a fix: dark `textTertiary` is not used on `surfaceContainer` (4.21:1); nothing in the app or the design uses that pair (`DESIGN_SYSTEM.md` section 9.1).
- Hints in Flutter: every input is filled `surfaceContainerHighest`, so the theme hint is `textSecondary` in light (`textTertiary` is 3.74:1 there, `textSecondary` 6.22:1) and `textTertiary` in dark (6.03:1); `shared/ui_kit/test/contrast_test.dart` asserts the token and the 4.5:1 ratio. The design `Text Field` mirrors this. The `Search field`, `Chat input`, `Pull bar` and Proxy editor fields are unfilled in the design (`color/border` stroke, `radius/sm2`, transparent over `color/background`), and Flutter builds them with `AppInputDecorations.outlined` in `shared/ui_kit`, which sets `filled: false` and its own enabled and focused borders instead of the theme fill; the hint style still comes from the theme. The placeholder is checked against `color/background`, not the Text Field fill. `Search Bar` (fill `surfaceVariant`) keeps its own fill and a placeholder that passes AA there. On the Text Field fill `color/border` is only 1.09:1 (light) and 1.46:1 (dark); Flutter draws the enabled border with the scheme `outline`, which was not compared.

## Design changes

### 2026-11-12: slash command picker and status dialog

Design pass for the chat slash commands (`docs/plan/2026-11-12-feat-chat-slash-commands-plan.md`, decision D11: design before Flutter code).

- `Slash command picker` (`31-controls.js`, component set `Filter=All|Rename`): the model selector's menu surface (`color/surface`, `radius/md`, `elevation/level2`, 366 px wide). Each row is the command name with its slash (`text/bodyMedium`, `color/textPrimary`) over a one-line description (`text/labelSmall`, `color/textTertiary`), padded `spacing/mdLg` x `spacing/sm`; the first row is highlighted with `color/secondaryContainer`, the fill the selected `Segmented backend` segment already uses, and on that row only the name, the hint and the description use `color/onSecondaryContainer` (`textTertiary` on `secondaryContainer` is under 4.5:1). `All` lists /summarize, /explain, /translate, /fix, /rename, /new, /status, /clear; `/rename` carries the argument hint `<title>` in `color/textTertiary`. `Rename` is the one-row filtered state.
- `Dialog status` (`33-messages-dialogs.js`, on `dialogShell`): title `Conversation status`, label and value rows Model, Server, Messages, Tool calls, Created, Updated, Tokens, Context, a context progress bar (the `Pull progress` track and bar: `color/surfaceVariant` track, `color/primary` bar, 6 px) and a Tertiary `Close` button. The sample values follow the PR B presentation notes (D14 labels for an unknown window are not drawn).
- Boards (`40-screens.js`): `Chat (picker)` (the picker floats 4 px above the input, whose Hint reads `/` in `color/textPrimary`) and `Dialog: status` (scrim plus the dialog over a chat). `chatBoard` now builds the `Chat` scaffold for all three, and `addScrim` is shared with `Dialog: add server`. They sit at column 2 of rows 1 and 4, so their twins at light x + 440 are free.
- Dark twins (`50-dark-and-labels.js`): `Chat (picker) (Dark)` gets a fresh `Chat input` with the typed `/` colour re-applied (the clone loses that override, like the Disabled send button) and the picker re-appended above it; `Dialog: status (Dark)` is a straight clone with the scrim rebound. `Components (Dark)` gained `Slash command picker` (both variants), `Dialog status` and `Snackbar`.
- `Snackbar` (`33-messages-dialogs.js`, 358 px): `Conversation cleared` (`text/bodyMedium`, `color/onInverseSurface`) and an `Undo` text button (`text/labelLarge`, `color/inversePrimary`, 48 px tall) on `color/inverseSurface`, `radius/sm2`, `elevation/level3`. Flutter's snack bar theme uses elevation 6, which has no token; level 3 is the nearest. The Undo button is a plain frame, not a `Button` instance, because the Tertiary button is `color/primary` and a nested override would be lost on clone.
- New tokens (user ruling 2026-11-12): `color/inverseSurface`, `color/onInverseSurface` and `color/inversePrimary`, with the values the built Flutter themes produce today (light `#372F28`, `#FEEEE3`, `#FEB877`; dark `#EFE0D5`, `#372F28`, `#87521B`). They are in `design/ref/tokens.json` and `shared/ui_kit/lib/src/colors/app_colors.dart` (`AppInverseColors`, `AppDarkColors`, `AppColors`), and both `ColorScheme.fromSeed` calls in `app_theme.dart` pin them, so the snack bar theme no longer depends on the seed. `parity.py` reads them without changes.
- `Chat (cleared)` (`40-screens.js`, column 2, row 2): title `New chat` (decision D7), the `Start a conversation` empty state, the chat input, and the snackbar floating 16 px above the bottom edge over the input (the FAB's margin). Its twin gets a fresh `Empty state` with `chat_bubble_outline`, like `Chat (empty) (Dark)`.
- `99-organize.js` files the new components and boards in their sections; `boards.json` lists the new names.
- `alpaca.fig` was regenerated (`fresh`, then `all`): `audit` and `file-check` report 0 failures, `parity.py` 0 mismatches, `determinism.sh` is identical.

### 2026-11-11: chat messages anchor to the bottom

User decision during Step 5 (G1 review): the `Chat` board's `Messages` region is bottom-aligned (`align: { main: 'MAX' }`, 12 px sides and top, 4 px bottom, `design/build/40-screens.js`), as the app's reversed list is, so the newest message sits above the input. This supersedes the D1 note that the board does not show anchoring. `Chat (Dark)` follows from the clone. `alpaca.fig` was regenerated (`fresh`, then `all`); `file-check` and `audit` report 0 failures, `parity.py` 0 mismatches and `determinism.sh` is identical.

### 2026-11-11: retest moves into the server card menu

User decision during Step 5 (G1 review): the `Server card` action row is `edit_outlined` and `more_vert` only (`design/build/32-cards-bars.js`), because retesting a connection is rarely used. `Retest connection` is the first item of the overflow menu, which the design still does not draw, alongside System prompt and Delete server. The row keeps its 48 px height. `Servers` and `Servers (Dark)` follow through the component. `alpaca.fig` was regenerated (`fresh`, then `all`): `file-check` and `audit` report 0 failures, `parity.py` 0 mismatches, and `determinism.sh` is identical. This supersedes the `refresh` icon in the D3 entry below.

### 2026-11-10: user messages on the right, server card overflow menu

Both follow user decisions of 2026-11-09 (D1 and D3 in `docs/alignment/2026-11-09-feat-design-migration.md`). D1 matches what the Flutter app already does. D3 is the spec for Step 3: until then the Flutter server card still has four trailing actions.

- **D1, right-aligned user message.** On the `Chat` board the `Message` `Role=User` instance sits at the right edge of the `Messages` region (`layoutAlign = 'MAX'` in `messageInstance`, `design/build/40-screens.js`). Assistant, Thinking and Streaming stay on the left. The board does not show the bottom-anchored list that Flutter uses (`reverse: true`), because a static board cannot show scrolling. `Chat (Dark)` keeps the placement (probed after a clean build: the user message is at x 58, width 320, align `MAX` on both boards). The API finding is in `design/SPIKES.md`.
- **D3, server card actions.** The `Server card` action row (`design/build/32-cards-bars.js`) is `refresh`, `edit_outlined` and `more_vert`. The system prompt and delete actions move into the overflow menu, which the design does not draw. The row keeps its 48 px height. `Servers` and `Servers (Dark)` follow, because the screens instance the component. The model card keeps both of its actions inline.

# Alpaca design system (OpenPencil)

Plan: `docs/alignment/2026-11-07-chore-openpencil-migration.md`. Spike results: `SPIKES.md`.

## Pinned versions

| Tool | Version | Checked |
|------|---------|---------|
| `@open-pencil/cli` | 0.16.0 | installed globally 2026-11-07 |
| `@open-pencil/mcp` / `openpencil-mcp` | 0.16.0 | installed |
| Desktop app | OpenPencil.app 0.16.0, bundle id `net.dannote.open-pencil` (upstream author; matches CLI version) | checked 2026-11-07 |

## Push delivery test (WP0.1)

Not run.

## Native choices

None yet (D8: record each deviation from the Penpot structure here, with its reason).

## Known gaps

- Dark shadows: Penpot used the light shadows on dark boards; `darkElevation1`-`3` in `shared/ui_kit/lib/src/shadows/app_shadows.dart` differ and are not built. `DESIGN_SYSTEM.md` lists different dark shadow values again (and dark levels 4 and 5 that Dart lacks); the doc needs a separate fix.

## Deviations from the plan

- Data is injected, not inline (D1): `design/build/run.sh` prepends `const TOKENS` and `const ICONS` (from `design/ref/`) to each script, because `eval` has no `require` or `fs`.
- `.gitignore` carries two lines for `design/`: `design/baseline/` and a negation `!design/build/` (the repo ignores `**/build/`).
- Stroke weight is a bound variable (user ruling): the prelude adds a design-only `Border` collection with `border/width` = 1 and `border/widthFocus` = 2 (the Flutter theme hard-codes 1 and 2 px outlines, so `tokens.json` has no entry); `frame()` binds `strokeWeight` to it.
- Spacing, Radius and Typography collections keep the default mode name `Mode 1`; only Color has Light and Dark.
- Component phases are split by group (`30-primitives.js`, `31-controls.js`, `32-cards-bars.js`, `33-messages-dialogs.js`) instead of one `30-components.js`.

## Accepted visual differences

- Spinner: Penpot's ring is a dashed-ellipse artefact; the build draws a clean 270 degree arc (dashed ellipse, 75 percent dash).
- Banner (Info): the message wraps one word earlier than the Penpot baseline.
- Banner: Retry is a `Button` (Tertiary) instance with a BOOLEAN `Show retry`; the Info variant has no Retry node (matching the dump, which counts 5 instances), so hiding is only exercised on Error.
- Button Disabled uses node opacity 0.38 (not a token).
- Model selector: the set's variants are spaced tighter than Penpot's stray gap.
- Field Error helper text wraps `e.g. http://` / `localhost:11434` where Penpot broke before `http` (renderer line breaking).
- FAB has a variant property `Label` and a TEXT property also called `Label`; consider renaming the text one.
- Model card: `Meta` text is fixed at 195 px wide (our measured natural width; Penpot's dump says 189) so the No variant does not wrap.
- Proxy editor: the nested Field is FILL width (266 px) where Penpot had a stale fixed 250.
- `Show chip` (Server card) and `Show retry` (Banner) BOOLEAN properties exist only on the variants that have the part.
- Text inside nested instances (Button, Chip, Status line, Field labels) is set with `instanceTextProp`; stable 0.16.0 cannot expose a nested instance's TEXT property on the parent.
- Pull progress bar is a fixed 80 px node (width cannot bind to a component property); screens resize it.
- `audit.js` reports about 59 `dumpNodesUnmatched`: Penpot icon `path` children (named `Vector` in OpenPencil instances); bindings on those vectors are checked separately.
- Message Thinking: the `Tool call` text keeps the emoji from the dump (`U+1F6E0 fetch_url`); the headless renderer draws any text run that contains an emoji as blank, so the exported PNG shows an empty line there (the layer, text and size are present).
- Dialogs: nested `Field` and `Segmented backend` instances are FILL width (310 px) where Penpot kept the stale fixed 320 and overflowed the 24 px padding by 10 px; the Add server `Status line` leading icon instance is named `Icon/check_circle_outline` (the dump says `ic_check_circle_outline`).
- Dialogs are four components on a script-local shell helper, not one slot-based `Dialog` (slot filling works on stable: SPIKES S13).
- Message `Streaming` has no Message text layer (as in the dump); the Spinner row replaces it.
- Colors and Typography boards (`35-foundations.js`): the Penpot boards used literal `sourcesanspro` and off-scale sizes (18/600 headings, 12/600 names, 11 and 13 px captions, 6 px swatch gap). Every text binds the nearest `text/*` token instead: title `headlineLarge`, group headings `titleMedium` (500, not 600), swatch names and hex values and spec captions `labelSmall` (12/500, not 11/400), the intro line `bodySmall` (14, not 13); the swatch gap is `spacing/xs` (4, not 6). Boards are therefore about 11 px (Colors, 1840 vs 1829) and 38 px (Typography, 1365 vs 1327) taller than the baseline.
- Colors and Typography sit at (0, 3000) and (1240, 3000) on the page, because the dump's (0, 0) is occupied by the icon components.
- Screens (`40-screens.js`): the six Tier 1 light screens sit at x 40 + 440 per column and y 5200 + 900 per row, below the foundations boards (the single-page file has no `Screens` page yet; the later layout phase moves them). The scrim binds `color/textPrimary` at 0.45 opacity, as the dump and `audit.js` expect; the plan's `surfaceContainerLowest` + `Dark` rule is for the dark clone.
- Screens: `Message` instances are resized to the dump's 320 px (the component is 480) and `Model selector` to 140 px (component 240); the `Pull bar` instance is 88 px tall (dump 64) because the Hint wraps in the headless renderer. On `Models`, the third card's `Meta` text is widened to 199 px on the instance (the component's fixed 195 wraps it). The `Proxy editor` on `Servers` and `Dialog: add server` keeps the FILL field (Save sits 16 px right of the baseline). Button labels render about 8 px wider in the headless renderer than in Penpot, so centred labels (Discover Servers, Test) sit 4 px left of the baseline.
- Dark clones (`50-dark-and-labels.js`): `Chat (Dark)` and `Servers (Dark)` are `clone()`s of the light screens with explicit `Dark` on the clone root, placed 440 px to the right of the twin at the same y (x 480, y 6100 and 7900). Append further light names to `DARK_CLONES` for Tier 2. They inherit the light screens' differences (Message `fetch_url` row blank, Proxy editor FILL field); shadows stay the light values (Known gaps).

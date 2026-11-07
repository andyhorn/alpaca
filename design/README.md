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
- `prelude.js` keeps `DEFAULT_STROKE_WEIGHT = 1` as a literal (no stroke-weight token exists); pass `strokeWeight` to override. Pending a ruling.
- Spacing, Radius and Typography collections keep the default mode name `Mode 1`; only Color has Light and Dark.

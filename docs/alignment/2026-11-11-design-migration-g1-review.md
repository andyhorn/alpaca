# Design migration: G1 review sheet

Step 5 reruns the harness (`+36: All tests passed!`) and the design export (34 crops). Pairs are Flutter on the left and the board on the right. Mark each pair `matches` or `accepted: reason`, then sign off G1 at the bottom.

## Differences that apply to every pair (accepted)

- The harness has no router, so no back arrow shows; `app_test.dart` checks `BackButton` on every screen below Home.
- Text fields stay focused in the harness where the boards show them unfocused.
- Flutter draws real elevation shadows; the boards' are lighter, and dark boards use light shadows (Flutter keeps `darkElevation1` to `3`).
- Fixture text differs from the boards.
- Servers: the card shows edit and ⋮ only, with `Retest connection` in the menu. The board was changed to match on 2026-11-11 (`design/README.md`, Design changes). The Laptop error wraps to two lines in Flutter against one line on the board; the long error text is fixture text.
- Models: the Pull field truncates its hint in Flutter (`models-pulling-*`), because its 48 dp prefix icon and the `Pull` button are wider than the design's. Accepted by the user on 2026-11-11.
- Aligned on 2026-11-11 after the pair review: Home tiles and Chat session rows now match the board's sizes (80 dp tile with an 8 dp gap; 72 dp rows); the servers screen has no divider and shows "No servers discovered" only after a scan; the Pull and Test buttons have no icon; dialog fields are unfilled and outlined (`AppInputDecorations.outlined`).
- Icon, text colour and font pass (2026-11-11): every compared icon and text string now matches the board's token, size and weight (136 text strings compared in light and dark; the only size difference is the floating field label, which rests at 16 px and floats to the board's 12 px). Fixes: the colour scheme's `onSurface` and `onSurfaceVariant` are the design's `textPrimary` and `textSecondary`; app bar, list tile, icon-button and default icon colours; Send arrow `onPrimary` (it was dark brown on brown); field prefix icons and hints `textTertiary` at 20 px; the model selector arrow 20 px `textSecondary`; text buttons 16 px; field text 16 px; helper text 14 px.
- Dialog layout (2026-11-11): dialogs are 358 dp wide with 24 dp padding and a 310 dp content column, 56 dp fields, a full-width 48 dp backend selector, 24 dp horizontal button padding, 16 dp above the actions, and the board's scrim; the dialog surface is no longer tinted. The system prompt counter reads `84 / 4096`.
- Chat: the board now bottom-anchors the messages like the app (design change 2026-11-11). The Flutter fixture shows four messages against the board's three, and its bubbles hug their text where the board's instances are 320 dp wide (accepted). The input row is 8 dp narrower and the Send circle 4 dp left of the board's because of its 48 dp tap area (accepted by the user).
- Dialog fields: Flutter's outlined field notches its label into the top border; the board draws the label inside the box above the value. Accepted.
- Dialog fixtures: the harness opens the Add server dialog empty, and the Load model dialog shows a text-selection handle because its field autofocuses; the boards show filled fields.
- Models: the harness scenes `models-*` use an LM Studio fixture, so the Pull bar and the trash action the boards draw are absent there; `models-pulling-*` shows the Pull bar.
- Chat: the `ModelSelector` is 120 px wide, the board keeps 140 px (see `docs/design-system/DESIGN_SYSTEM.md` 10.1).
- Discovery: the gap between the button and the cards is 8 dp against about 24 on the board. The button's search icon was removed from the app on 2026-11-11 to match the board.

## Pairs

The side-by-side images are not committed. Regenerate them: run the harness (`apps/alpaca_app/test/screenshots/out/`), run `design/verify/export-screens.sh OUT_DIR`, then `magick out/X.png -resize 780x a.png` and `magick a.png OUT_DIR/X.png +append pair.png`.

| Pair | Verdict | Note |
|------|---------|------|
| chat-dark | | |
| chat-empty-dark | | |
| chat-empty-light | | |
| chat-light | | |
| chat-no-models-dark | | |
| chat-no-models-light | | |
| dialog-add-server-dark | | |
| dialog-add-server-light | | |
| dialog-delete-chat-dark | | |
| dialog-delete-chat-light | | |
| dialog-load-model-dark | | |
| dialog-load-model-light | | |
| dialog-system-prompt-dark | | |
| dialog-system-prompt-light | | |
| home-dark | | |
| home-light | | |
| models-dark | | |
| models-empty-dark | | |
| models-empty-light | | |
| models-light | | |
| models-pulling-dark | | |
| models-pulling-light | | |
| servers-dark | | |
| servers-discovered-dark | | |
| servers-discovered-light | | |
| servers-empty-dark | | |
| servers-empty-light | | |
| servers-light | | |
| sessions-dark | | |
| sessions-empty-dark | | |
| sessions-empty-light | | |
| sessions-error-dark | | |
| sessions-error-light | | |
| sessions-light | | |

G1 sign-off: ______

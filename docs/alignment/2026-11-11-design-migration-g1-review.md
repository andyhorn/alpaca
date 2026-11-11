# Design migration: G1 review sheet

Step 5 reruns the harness (`+36: All tests passed!`) and the design export (34 crops). Pairs are Flutter on the left and the board on the right. Mark each pair `matches` or `accepted: reason`, then sign off G1 at the bottom.

## Differences that apply to every pair (accepted)

- The harness has no router, so no back arrow shows; `app_test.dart` checks `BackButton` on every screen below Home.
- Text fields stay focused in the harness where the boards show them unfocused.
- Flutter draws real elevation shadows; the boards' are lighter, and dark boards use light shadows (Flutter keeps `darkElevation1` to `3`).
- Fixture text differs from the boards.
- Servers (deviation from the board, user decision 2026-11-11): the retest action moves into the ⋮ menu as `Retest connection`, so the card shows edit and ⋮ inline instead of the board's refresh, edit and ⋮. The board is not changed. This widens the info column (the Laptop error now wraps to two lines, not three); a long name can still wrap the Active chip under it, which is accepted.
- Open question for the user: the Pull field truncates its hint, because its 48 dp prefix icon and the `Pull` button are wider than the design's 20 dp icon and tertiary button. The spec does not say which to change, so it is left as is.
- Chat: the `ModelSelector` is 120 px wide, the board keeps 140 px (see `docs/design-system/DESIGN_SYSTEM.md` 10.1).
- Discovery: the Flutter button carries a search icon the board does not draw, and the gap between button and cards is 8 dp against about 24 on the board.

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

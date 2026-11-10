# Handoff: design migration, Step 3b (servers card)

Paste the prompt below into a new session started in `/Users/andrew/Development/alpaca`.

---

Continue the design migration in `docs/alignment/2026-11-09-feat-design-migration.md`. Read its "Progress" section, then the Gap inventory rows S1, S2 and F1, then "Decisions" (D3) and "Step 3". Steps P, 0, 1, 1a, 2 and 3a are done and merged to `main` (`819ffd5` is the latest commit). Step 3 was split into three sub-branches, each graded with the rigor grade-loop, committed and merged before the next:

- 3a models: done.
- **3b servers: do this now**, on a new branch `feat/design-step3-servers` from `main`. It covers S1 (server card with a ⋮ overflow menu), S2 alignment (`crossAxisAlignment` in `servers_view.dart:64`) and F1 for the Proxy field (`apps/alpaca_app/lib/src/views/web_proxy_editor.dart`).
- 3c navigation (D2 nested routes, `build_runner`, back-arrow `app_test.dart` case, Chat app-bar recheck at 390 px): after 3b. Not part of this session.

The user decided: D3 overflow menu. Refresh and edit stay inline as 48 px targets. System prompt and delete move into a `more_vert` `PopupMenuButton`. The `System prompt` tooltip test (`app_test.dart:512`) changes to open the menu and tap the item. Keep the S1 test anchors: a `Card` ancestor of the name, the Active chip and the check icon (`app_test.dart:439-446`, `servers_view_test.dart:174-195`), and the `Icons.bolt_outlined` set-active button (`app_test.dart:430,488`). The design's server card spec is `design/build/32-cards-bars.js:257-320` (refresh, edit_outlined, more_vert). OpenPencil is the only design source of truth; never use Penpot. No `Co-Authored-By` etc. beyond the attribution lines in the session's system reminder.

The user's instruction for this work: run the grade-loop on each sub-branch, then commit and merge (with `--no-ff`, no remote, no PR). Commit only after the grade-loop passes.

What 3a left that you can reuse:

- `AppInputDecorations.outlined(ColorScheme, {hintText, prefixIcon})` in `shared/ui_kit` is the F1 recipe (unfilled, `outline` stroke, `radiusSm2`, `primary` when focused). Use it for the Proxy field. The Chat input, Pull bar and Search field already use it.
- `AppColors.getTextPrimaryColor`, `getTextSecondaryColor` and `getTextTertiaryColor` take a `Brightness`. `colorScheme.onSurface` is NOT `textPrimary`, so use these getters where the design says `textPrimary` and so on.
- `AppSpacing` and `AppShapes` tokens are used for padding and gaps.
- The model card is the pattern: the `ListTile` is replaced by a `Padding` and `Row` layout, with a private `_ModelCardInfo` widget (`features/models/models_presentation/lib/src/models/views/model_card.dart`). Tests are in `.../test/models/views/model_card_test.dart`: text colours in both themes via `AppTheme.lightTheme` and `darkTheme`, `meetsGuideline(androidTapTargetGuideline)` wrapped in `tester.ensureSemantics()`, and a decoration assertion.
- Test font: `flutter test` renders with Ahem (1 em per glyph), so wrap and width assertions are meaningless in widget tests. The plan's "server card names do not break mid-word at 390 px" check cannot be a plain widget test. Either load the real Figtree with `FontLoader` in the test, or make the check structural (the name is in an `Expanded`/`Flexible` and the actions are fixed width), and cover the visual in the harness. Say which you chose in the PR.
- Date text: `meta` lines built from `modifiedAt` use the local timezone, so match with `find.textContaining`.

Open advisories from the 3a review (score 90, nothing blocking). Fix the ones that touch 3b files, and record the rest for Step 5:

- `_ModelCardInfo` adds `AppSpacing.sm` vertical padding the spec does not have, so Flutter model cards are about 13 dp taller than the board (30 dp for the loaded card). Check whether the server card needs the same care.
- The Pull field truncates its hint ("llama3:...") where the board shows it in full: the prefix-icon inset or `contentPadding` is wider than the design's `mdLg`/`md` padding. If you adjust `AppInputDecorations.outlined` for the Proxy field, you change all four fields, so recheck Pull and Search in the harness.
- `AppInputDecorations.outlined` does not set `disabledBorder`. The theme's is the same radius (8), so it works, but the helper's doc comment overstates it.
- No widget test covers the Search field decoration or the progress-card colours.
- `_InstanceRow.build` calls `Theme.of(context).brightness` several times where one local would do.
- The light Models scene shows no Pull bar. That is the fixture's `canPull` capability, not a regression.

How this environment works:

- **Running tests.** The VGV hook (`block-cli-workarounds.sh`) blocks any Bash command part starting `flutter test` or `dart test`, including inside a heredoc commit message. Use the very_good_cli MCP `test` tool (load it with ToolSearch `select:mcp__plugin_vgv-ai-flutter-plugin_very-good-cli__test`; set `directory` to the package path). The harness: `directory` = `apps/alpaca_app`, `paths` = `["test/screenshots"]`, `tags` = `screenshots`, `run_skipped` = true, `update_goldens` = true; it must report `+36: All tests passed!`. `flutter analyze` works from Bash.
- **Verify.** `./scripts/verify.sh` from Bash: 15 sections, each "No issues found!" and "All tests passed!". Put `$ ./scripts/verify.sh` as the first line of the output file, redirect to it in the scratchpad, add `exit=$?`. Rerun it after every code change.
- **Formatter hook.** A PostToolUse hook reformats files after an Edit and can rewrite unrelated lines (it rewrote 80 lines of `app_colors.dart` in 3a). If an Edit produces unrelated diff noise, `git checkout` the file and re-apply the change with a Python script, which does not trigger the hook. Format only files you changed. `sed -i` needs an empty-string argument on macOS, so use Edit or Python.
- **Commit messages.** Write to a file and use `git commit -F`. End them with the attribution lines from the session's system reminder.
- **No real model servers.** Nothing may contact a real server (bigmac.local, LAN hosts, localhost ports 11434 or 1234), not even a GET. Tests and scenes use the in-memory fakes in each feature's `test/support`. Discovery must never scan the network in tests. State this in every worker brief.
- **Grading.** Follow the rigor `grade-loop`: build a packet in the scratchpad with the task quote, `strictness:balanced` (pass 85, MUST-FIX cap 3), an acceptance checklist, claims, the verify output, the harness command and output (the reviewer cannot run commands, and it failed 3a round 1 for a harness claim with no output), `git status --short --untracked-files=all`, and the diff. Save the harness result and `export-screens.sh` output to files and cite them. Regenerate screenshot pairs after the last code change.
- **Comparing with the board.** Run the harness (writes 36 PNGs to `apps/alpaca_app/test/screenshots/out/`), run `design/verify/export-screens.sh OUT_DIR` (writes 34 crops at 2x), then make pairs with `/opt/homebrew/bin/magick out/X.png -resize 780x a.png` and `magick a.png OUT_DIR/X.png +append pair.png` (Flutter on the left, board on the right). The harness has no router, so there are no back arrows (3c). The harness leaves text fields focused where the boards show them unfocused: note it, don't call it a mismatch. Servers scenes: `servers-*` and `servers-wide-light` (1024 px).
- **Other.** The user merges with `--no-ff`. `feat/lm-studio-support` is an old branch and not part of this work. The data layer (`chat_data`, `servers_data`) still uses `DateTime.now()`; under `testWidgets`, `clock` is FakeAsync's clock, so tests that build displayed timestamps use `clock.now()`.

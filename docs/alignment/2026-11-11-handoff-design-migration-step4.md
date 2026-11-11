# Handoff: design migration, Step 4 (discovery fix) and Step 5

Paste the prompt below into a new session started in `/Users/andrew/Development/alpaca`.

---

Continue the design migration in `docs/alignment/2026-11-09-feat-design-migration.md`. Read its "Progress" section, then "Step 4" and "Step 5". Steps P, 0, 1, 1a, 2, 3a, 3b and 3c are done and merged to `main` (3c: `52efa4b`, merged in `4e650d9`). Step 4 is optional (S2, S4: rebuild the discovered server card as the design's info column, reshape `ServerDiscoveryView`, drop the `kReleaseMode` gate, inject a fake discovery source). Ask the user whether to do it or go straight to Step 5 (final pass, the user's visual gate G1, docs).

What 3c changed:

- Routes are nested: Chat, Models and Servers are children of Root, ChatSession is a child of Chat (`apps/alpaca_app/lib/routes/route_names.dart`, `route_names.g.dart` regenerated with `dart run build_runner build` from `apps/alpaca_app`). `router.dart` nests the `GoRoute`s. `AppBar` now adds the back arrow; `app_test.dart` has a case that drives the real router.
- `ModelSelector` width went from 140 to 120 so the Chat title shows "Proxy chat" with the arrow at 390 px (it was "Proxy ch…" at 140). The board keeps 140.

Advisories collected for Step 5:

- Add a 390 px widget test asserting the Chat title is not ellipsized with a `BackButton`; recheck `chat-wide-light` at selector width 120. The 390 px check was done by a temporary harness scene (reverted), so nothing guards it.
- Record the 140 to 120 selector width as a deliberate deviation from the board (Flutter's leading is 56 px plus 16 px spacing; the board uses 24 px plus a small gap).
- `router.dart` builders sit three levels deep: extract them. Rewrap the comment near `router.dart:56-57`.
- Add `expect(find.byType(BackButton), findsNothing)` after each return to `/` in the back-arrow test (optional).
- Older advisories from 3a and 3b, listed in `docs/alignment/2026-11-11-handoff-design-migration-step3c.md`.

How this environment works:

- **Running tests.** The VGV hook (`block-cli-workarounds.sh`) blocks any Bash command part starting `flutter test` or `dart test`, including inside a heredoc commit message. Use the very_good_cli MCP `test` tool (load it with ToolSearch `select:mcp__plugin_vgv-ai-flutter-plugin_very-good-cli__test`; set `directory` to the package path). The harness: `directory` = `apps/alpaca_app`, `paths` = `["test/screenshots"]`, `tags` = `screenshots`, `run_skipped` = true, `update_goldens` = true; it must report `+36: All tests passed!`. `flutter analyze` works from Bash. `dart run build_runner build` should work from Bash: confirm the hook allows it.
- **Verify.** `./scripts/verify.sh` from Bash: 15 sections, each "No issues found!" and "All tests passed!". Put `$ ./scripts/verify.sh` as the first line of the output file, redirect to it in the scratchpad, add `exit=$?`. Rerun it after every code change. Note that `flutter test` run without the `screenshots` tag still compares goldens when a stale `out/` exists, so regenerate the harness output before reading a failure there as real.
- **Formatter hook.** A PostToolUse hook reformats files after an Edit and can rewrite unrelated lines. `dart format` on a whole directory also reflows untouched test files: format only files you changed, and `git checkout` anything unrelated. If an Edit produces diff noise, re-apply the change with a Python script, which does not trigger the hook. `sed -i` needs an empty-string argument on macOS.
- **Commit messages.** Write to a file and use `git commit -F`. End them with the attribution lines from the session's system reminder.
- **No real model servers.** Nothing may contact a real server (bigmac.local, LAN hosts, localhost ports 11434 or 1234), not even a GET. Tests and scenes use the in-memory fakes in each feature's `test/support`. State this in every worker brief.
- **Grading.** Follow the rigor `grade-loop`: build a packet in the scratchpad with the task quote, `strictness:balanced` (pass 85, MUST-FIX cap 3), an acceptance checklist, claims, the verify output (full, not truncated), the harness command and output saved verbatim with its exit status (the reviewer cannot run commands), `git status --short --untracked-files=all`, and the diff path. State attributions for any visual difference carefully (layout versus fixture): 3b round 1 failed on a misattributed claim. Do not include prior scores in a packet. From round 2, add the prior must-fix items and the review journal.
- **Comparing with the board.** Run the harness (writes 36 PNGs to `apps/alpaca_app/test/screenshots/out/`), run `design/verify/export-screens.sh OUT_DIR` (writes 34 crops at 2x), then make pairs with `/opt/homebrew/bin/magick out/X.png -resize 780x a.png` and `magick a.png OUT_DIR/X.png +append pair.png` (Flutter on the left, board on the right). The harness has no router, so a back arrow cannot show there. It leaves text fields focused where the boards show them unfocused: note it, don't call it a mismatch.
- **Merging.** The user wants each sub-branch graded, committed only after the grade-loop passes, then merged with `--no-ff` (no remote, no PR), the plan's Progress table updated, and the merged branch deleted. `feat/lm-studio-support` is an old branch, already an ancestor of `main`, and not part of this work: leave it. After 3c, write the handoff for the next step.
- **Other.** The data layer (`chat_data`, `servers_data`) still uses `DateTime.now()`; under `testWidgets`, `clock` is FakeAsync's clock, so tests that build displayed timestamps use `clock.now()`. OpenPencil is the only design source of truth; never use Penpot.

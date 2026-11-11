# Handoff: design migration, Step 3c (navigation)

Paste the prompt below into a new session started in `/Users/andrew/Development/alpaca`.

---

Continue the design migration in `docs/alignment/2026-11-09-feat-design-migration.md`. Read its "Progress" section, then the Gap inventory row T7, then "Decisions" (D2) and the Navigation part of "Step 3". Steps P, 0, 1, 1a, 2, 3a and 3b are done and merged to `main` (`a52660f` is the latest commit). The merged step branches are deleted. Step 3 was split into three sub-branches, each graded with the rigor grade-loop, committed and merged before the next:

- 3a models: done. 3b servers: done.
- **3c navigation: do this now**, on a new branch `feat/design-step3-navigation` from `main`. It covers T7 (every screen except Home has a back arrow) through D2 (nested routes, so `AppBar` adds the back arrow itself).
- Step 4 (discovery fix, optional) and Step 5 (final pass, the user's visual gate G1 and docs) follow. The user wants a polish phase at the end, so collect small advisories for Step 5 instead of chasing them here.

Scope for 3c, from the plan:

- The routes are annotated in `apps/alpaca_app/lib/routes/route_names.dart` (`Root`, `Chat`, `ChatSession`, `Models`, `Servers`, with `ChatSession` at `chat/:sessionId`) and generated into `route_names.g.dart`. They are built as flat sibling `GoRoute`s in `apps/alpaca_app/lib/src/router.dart`, and navigation uses `.go()`, so no `BackButton` appears. Verify this before you change anything.
- Give child routes a `parent` in their `@Route(...)` annotations so that `simple_routes` generates relative child paths. The plan says `simple_routes` adds a leading slash unless the class is a `ChildRoute`, and `go_router` child routes need relative paths. Check this against the package source (`simple_routes` and `simple_routes_generator` in the pub cache) before you rely on it.
- Make `ChatSession` a child of `Chat`, with path `:sessionId`. Decide with the plan whether `Models` and `Servers` are children of `Root`.
- Run `dart run build_runner build` from `apps/alpaca_app`. This step is required.
- Parent screens stay mounted offstage, so a session open also keeps `ChatSessionsScreen`'s bloc alive. The plan says to accept that.
- Recheck the `app_test.dart` cases that rely on offstage finders and route changes (`router.go('/servers')` and `router.go('/chat')` near lines 485 and 492, and the "switching the active server" cases near line 434). Update them if nested routes change what is on screen.
- The check: an `app_test.dart` case drives the real router and confirms a `BackButton` on Chat, the session, Models and Servers. The harness has no router, so the back arrow is checked here and not in the harness.
- Also recheck the Chat app bar at 390 px, because a back arrow narrows its title area. Gap C2 (the compact model selector) was meant to stop the title being cut to "Proxy c…"; confirm it still holds with the arrow.

What earlier steps left that you can reuse or must not break:

- `AppColors.getTextPrimaryColor`, `getTextSecondaryColor` and `getTextTertiaryColor` take a `Brightness`. `colorScheme.onSurface` is NOT `textPrimary`.
- `AppInputDecorations.outlined(ColorScheme, {hintText, prefixIcon})` in `shared/ui_kit` is the unfilled field recipe. Do not change it in 3c.
- The Servers screen's ⋮ menu is the way to reach System prompt and Delete (tooltip `More actions`). Tests open it first.
- Open advisories from 3b, for Step 5, not 3c: the server card's info column is about 160 dp at 390 px against about 210 dp on the board (the accepted cost of D3's 48 px targets); the tap-target test runs under the default theme, not `AppTheme`; the spinner inset `14` and `_ActiveChip` literals are not tokens; the card colour test does not assert the `more_vert` colour; the Proxy field is only covered by a widget test because the harness scene has no footer.
- Open advisories from 3a, for Step 5: `_ModelCardInfo` adds about 13 dp of vertical padding the spec does not have; the Pull field truncates its hint; `AppInputDecorations.outlined` does not set `disabledBorder` and its doc comment overstates that; no widget test covers the Search field decoration or the progress-card colours; `_InstanceRow.build` reads `Theme.of(context).brightness` several times; the light Models scene shows no Pull bar because of the fixture's `canPull` capability.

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

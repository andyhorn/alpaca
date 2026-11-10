# Handoff: design migration, Step 3 (Models, servers and navigation)

Paste the prompt below into a new session started in `/Users/andrew/Development/alpaca`.

---

Continue the design migration in `docs/alignment/2026-11-09-feat-design-migration.md`. Read its "Progress" section first, then the Gap inventory rows T7, F1, M1, M2 and S1, S2, then "Decisions" (D2, D3) and "Step 3: Models, servers and navigation". Steps P, 0, 1, 1a and 2 are done and merged to `main` (`b171b62` is the latest commit). Do Step 3 next, as written in the plan, on a new branch from `main`. Step 3 is large: it has seven items plus navigation. Consider splitting it into sub-branches (for example models, servers card, navigation), each merged before the next, and tell the user how you split it.

The user has already decided:

- D2: nested routes, so the back arrow is automatic (this step).
- D3: overflow menu on the server card. Refresh and edit stay inline as 48 px targets. System prompt and delete move into a `more_vert` (⋮) `PopupMenuButton`. The model card keeps both of its actions inline. The design side is done (Step 1a).
- D1: user messages on the right. Done in Step 2.
- `package:clock` for pinned time (Step 0).
- OpenPencil is the only design source of truth. Never use Penpot as a reference.

What Steps 1 and 2 left that you build on:

- `ui_kit`'s theme sets `scaffoldBackgroundColor` to `background`, fills `Card` with `surface`, and sets `outline` and `outlineVariant` to `border`. `colorScheme.surface` is `color/surface` and `colorScheme.outline` is `color/border`.
- `AppColors.getTextPrimaryColor(Brightness)` and `AppColors.getTextTertiaryColor(Brightness)` exist. `AppButtonStyles.secondary(ColorScheme)` is the tonal button style. `colorScheme.onSurface` is NOT pinned to `textPrimary` (it comes from the seed), so use the `AppColors` getters when the design says `textPrimary`. Step 2's grade-loop failed round 1 on exactly this.
- `models_presentation` and `servers_presentation` depend on `ui_kit` by path, so importing `package:ui_kit/ui_kit.dart` is fine.
- The F1 recipe is in `features/chat/chat_presentation/lib/src/chat/views/chat_input.dart`: `filled: false`, plus `border`, `enabledBorder` and `focusedBorder` with `AppShapes.radiusSm2Border` and `colorScheme.outline`; the focused border uses `primary`. Copy it for the Pull bar, the Search field and the Proxy field. Setting `border` alone is not enough, because the theme's `enabledBorder` and `focusedBorder` take precedence. The theme fill stays (`shared/ui_kit/test/contrast_test.dart` asserts it).
- Step 2 test patterns to reuse: `features/chat/chat_presentation/test/chat/views/message_bubble_test.dart` (asserts colours against `AppTheme.lightTheme` / `darkTheme`, both brightnesses) and `chat_input_test.dart` (asserts the `InputDecoration`).
- The compact app-bar title still lacks a back arrow. Step 3's navigation work adds it, which narrows the title, so recheck the Chat app bar at 390 px afterwards (the model selector is 140 px wide).

How this environment works:

- **Running tests.** The VGV Flutter plugin hook (`block-cli-workarounds.sh`) blocks any Bash command part whose first two words are `flutter test` or `dart test`. It splits commands on `;`, `&` and `|`, line by line, and a heredoc commit message counts too.
  - Run tests with the very_good_cli MCP `test` tool. Load it first with ToolSearch (`select:mcp__plugin_vgv-ai-flutter-plugin_very-good-cli__test`). For one package, set `directory` to the package path. For the harness, call it with `directory` = `apps/alpaca_app`, `paths` = `["test/screenshots"]`, `tags` = `screenshots`, `run_skipped` = true, `update_goldens` = true. Do not set `dart: true`.
  - Run `./scripts/verify.sh` from Bash; the hook allows it. It is the verify command: 15 sections, each of which must print "No issues found!" and "All tests passed!". Write `$ ./scripts/verify.sh` as the first line of the output file, redirect the output to it, and add `exit=$?`, so you can cite the command, the full output and the exit status.
  - Do not write a wrapper script to get around the hook.
  - Step 3 needs `dart run build_runner build` for `simple_routes`. Check whether the hook blocks it before you plan around it. If it does, tell the user.
- **Formatting.** Do not run `dart format` over directories. Format only the files you changed. A PostToolUse hook also reformats files after an Edit, so re-read a file before a second edit if the formatter ran. It will re-wrap formatter-only noise you try to revert.
- **macOS tools.** `sed -i` needs an empty-string argument on macOS and fails otherwise. Use the Edit tool instead.
- **Commit messages.** Write the message to a file and use `git commit -F <file>`. Commit only when the user asks. The user merges with `--no-ff` merge commits, and the repo has no remote and no PR. Commit messages end with the attribution lines from the session's system reminder.
- **Builder agents.** They cannot add dependencies (`flutter pub add` is blocked) and they lack the MCP `test` tool, so you run their tests.
- **No real model servers.** Nothing may contact a real model server: not bigmac.local, not LAN hosts, not localhost model ports (Ollama :11434, LM Studio :1234), and not even a read-only GET. Every worker brief must state this ban explicitly. All scenes and tests use in-memory fakes. Server discovery must never scan the network in tests.
- **Worktrees.** A builder in an isolated worktree starts from the last commit. There are no leftover worktrees now.
- **Grading.** Grade each deliverable with the rigor grade-loop before you call it done. Paste verbatim command output into the packet, including the exact command and the harness result line: the reviewer cannot run commands, and it fails the gate on claims without output. Save outputs to files in the scratchpad and cite them. Re-render any screenshot pair after the last code change and before you cite it; Step 2 cited a stale pair and lost points for it.

How to compare a screen with its board (harness plus the design export):

1. Run the harness through the MCP tool. It writes 36 PNGs to `apps/alpaca_app/test/screenshots/out/` (gitignored).
2. `design/verify/export-screens.sh OUT_DIR` from the repo root writes the 34 board crops at 2x.
3. ImageMagick is at `/opt/homebrew/bin/magick`. Resize the Flutter PNG to 780 px wide and `+append` it with the board crop to make a side-by-side pair (Flutter on the left, board on the right).

Open items you may meet:

- The harness imports the feature packages' `test/support` fakes through relative paths.
- The data layer (`chat_data`, `servers_data`) still uses `DateTime.now()`.
- Under `testWidgets`, `clock` is FakeAsync's clock. A widget test that builds timestamps for display must use `clock.now()`, not `DateTime.now()`.
- The harness has no router, so the back arrow cannot appear in harness scenes. The plan's check is an `app_test.dart` case that drives the real router and finds a `BackButton` on Chat, the session, Models and Servers.
- The harness leaves the Chat input focused, while the boards show it unfocused. The same will apply to the Pull bar, Search and Proxy fields: note the focus difference rather than calling it a mismatch.
- The send button and the model selector look greyed in the chat scene because of the fixture state. Check whether the same happens in the Models and Servers scenes before treating it as a bug.
- Stroke visibility: `border` (`#E8E0D8` light) is faint on the background and on the tan fill. The design specifies it. Judge it at the G1 gate in Step 5.
- The hint contrast for F1 fields is covered indirectly by `shared/ui_kit/test/contrast_test.dart` (the theme hint is `textSecondary` in light and `textTertiary` in dark, both asserted on `background`).
- Existing test anchors for the server card (S1): a `Card` ancestor of the name, the Active chip and the check icon (`app_test.dart:439-446`, `servers_view_test.dart:174-195`); the `Icons.bolt_outlined` set-active button (`app_test.dart:430,488`); and the `System prompt` tooltip (`app_test.dart:512`, which changes to open the menu and tap the item).
- `feat/lm-studio-support` is an old branch that is not part of this work.

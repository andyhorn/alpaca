# Handoff: design migration, Step 1

Paste the prompt below into a new session started in `/Users/andrew/Development/alpaca`.

---

Continue the design migration in `docs/alignment/2026-11-09-feat-design-migration.md`. Read its "Progress" section first, then the Gap inventory rows T1, T2, T3, T5, T6 and T8, and "Step 1: Theme foundation". Steps P and 0 are done and merged to `main` (`fb192cc`). Do Step 1 next, as written in the plan, on a new branch from `main`. Step 1a (the design edits for D1 and D3) is independent and can come later.

The user has already decided:

- D1: user messages on the right, in the design and in Flutter.
- D2: nested routes, so the back arrow is automatic.
- D3: an overflow menu on the server card.
- `package:clock` for pinned time (done in Step 0).
- OpenPencil is the only design source of truth. Never use Penpot as a reference.

How this environment works:

- **Running tests.** The VGV Flutter plugin hook (`block-cli-workarounds.sh`) splits each Bash command on `;`, `&` and `|`, line by line. It blocks any part whose first two words are `flutter test` or `dart test`. A commit message passed through a heredoc counts too, if any part of one of its lines (after `;`, `&` or `|`) starts with those words.
  - Run tests with the very_good_cli MCP `test` tool. For the harness, call it with:
    - `directory` = `apps/alpaca_app`
    - `paths` = `["test/screenshots"]`
    - `tags` = `screenshots`
    - `run_skipped` = true
    - `update_goldens` = true
  - Do not set `dart: true`. The tool's schema says `run_skipped` applies only to Dart tests, but it is passed through for Flutter too, and `dart: true` would run `dart test` on a Flutter package.
  - Run `./scripts/verify.sh` from Bash; the hook allows it. It is the verify command: 15 sections, each of which must print "No issues found!" and "All tests passed!".
- **Commit messages.** Write the message to a file and use `git commit -F <file>`.
- **Builder agents.** They cannot add dependencies, because `~/.claude/scripts/deny-bash-writes.sh` blocks `flutter pub add`. Add any dependency in the main session before you dispatch a builder. They also lack the MCP `test` tool, so you run their tests.
- **No real model servers.** Nothing may contact a real model server: not bigmac.local, not LAN hosts, not localhost model ports (Ollama :11434, LM Studio :1234), and not even a read-only GET. Every worker brief must state this ban explicitly. All scenes and tests use in-memory fakes.
- **Worktrees.** A builder in an isolated worktree starts from the last commit. Commit any plan or doc changes it needs first, with the user's go-ahead.
- **Commits and merges.** Commit or push only when the user asks. The user merges with `--no-ff` merge commits, and the repo has no remote.
- **Grading.** Grade each deliverable with the rigor grade-loop before you call it done.

Open items you may meet:

- The harness imports the feature packages' `test/support` fakes through relative paths.
- The data layer (`chat_data`, `servers_data`) still uses `DateTime.now()`.
- Leftover agent worktrees exist under `.claude/worktrees/`. One of them, `agent-ae4adff968f3a0fe7`, held the throwaway harness and is no longer needed. Ask before you remove any of them.

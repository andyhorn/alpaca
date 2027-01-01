# release-please breaking-change verification (issue #62, AC-4)

Both breaking-change forms are accepted by the shared validator
(`scripts/check-conventional-commit.sh`) and produce a major version bump
under release-please's default versioning strategy.

## Scope: commit messages vs PR titles

AC-4 as written asks for both forms to be accepted by both commit and
PR-title validation. That is not achievable for the `BREAKING CHANGE:`
footer, and the criterion is scoped accordingly:

- `!` (`feat!: ...` / `feat(scope)!: ...`) is accepted by **both** the
  commit check and the PR-title check (`--title` mode).
- `BREAKING CHANGE:` is a footer, and PR titles are single-line, so a
  title cannot carry one. The validator therefore **rejects** a
  `BREAKING CHANGE:` footer in `--title` mode (enforced and tested in
  `tests/verify-conventional-commits.sh`), and the footer is accepted
  only in commit messages. A breaking change in a PR title must use the
  `!` form.

The major-bump evidence below covers both forms as commit messages, which
is what release-please reads; the title-side evidence is the `--title`
acceptance of `!` and rejection of the footer.

## Fixture

`tests/fixtures/release-please/breaking-changes.log` (SHA-256:
`38ead6187c3ecab1e7181117ec4352f9f4782361f554fcf2aa69601092bb4661`):

```
feat(api)!: drop v1 endpoints
---
fix: handle null

BREAKING CHANGE: the v1 API is removed; clients must use v2.
---
fix: correct a typo in the README
```

Each `---`-separated block is one commit: a `!` breaking change, a
`BREAKING CHANGE:` footer breaking change, and a non-breaking `fix:` control.

## Dry-run

Command (run from the repo root; uses the pinned `release-please` library
directly, no GitHub API):

```bash
node dry-run-release-please.mjs
```

The library is pinned in `tools/release-please/package.json` and locked in
`tools/release-please/package-lock.json` (release-please 17.13.1). If
`tools/release-please/node_modules` is missing, the script installs it with
`npm ci` (network access needed once); after that it runs offline. It never
resolves the library from the `~/.npm/_npx` cache or a global install, whose
version is unpinned.

The script builds a scratch repo with a manifest version of `1.2.3`, replays
the fixture, parses the commits with release-please's own
`parseConventionalCommits`, and applies its `DefaultVersioningStrategy`.

Observed output:

```
=== parsed commits ===
fix: correct a typo in the README breaking=false
fix: handle null breaking=true
feat(api): drop v1 endpoints breaking=true
chore: initial commit breaking=false
=== next version: 1.2.3 -> 2.0.0 ===
```

Both breaking forms are detected (`breaking=true`) and the result is a major
bump: **1.2.3 -> 2.0.0**. The non-breaking control alone would bump only the
patch version.

`scripts/verify-release-please-breaking.sh` (run by `./scripts/verify.sh`)
re-runs the dry-run against the pinned library and asserts on its output
(both breaking forms parse as `breaking=true`, next version
`1.2.3 -> 2.0.0`), and also re-checks the fixture, the validator acceptance
of both forms, and that this document records the fixture hash, the dry-run
command, and the major bump. The major-bump claim is therefore re-proven on
every `./scripts/verify.sh` run, not taken from this document alone.
`tests/verify-conventional-commits.sh` additionally checks the title side:
`--title` accepts `feat!: ...` and `feat(scope)!: ...` and rejects a
`BREAKING CHANGE:` footer.

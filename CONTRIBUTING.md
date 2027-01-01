# Contributing

## Commit messages and PR titles

Commit messages — not only PR titles — must be
[Conventional Commits](https://www.conventionalcommits.org):

```
<type>(<optional scope>)!?: <description>
```

The allowed types and rules are defined once, in
[`config/conventional-commits/types.txt`](config/conventional-commits/types.txt),
and enforced by [`scripts/check-conventional-commit.sh`](scripts/check-conventional-commit.sh).
Both the local hook and CI read that definition; do not duplicate the type
list elsewhere. Example: `feat(chat): stop a generation in progress`.

Breaking changes are marked with `!` before the colon — `feat!: ...` or
`feat(scope)!: ...` — or, in a commit message, with a `BREAKING CHANGE:`
footer in the body. The `!` form is accepted by both the commit and PR-title
checks; the `BREAKING CHANGE:` footer is a commit-message-only form, because
PR titles are single-line and cannot carry a footer, and the PR-title check
rejects it. Either form in a commit message triggers a major version bump
(see [Releases](#releases)).

### Local setup

Run once after cloning:

```bash
scripts/setup-hooks.sh
```

This sets `core.hooksPath` to `.githooks`, installing a `commit-msg` hook
that rejects a non-conforming commit before it is created. The hook is fast
feedback only: CI re-checks every commit in a PR with the `Commit messages`
check, so `--no-verify` does not bypass enforcement. The `PR title` and
`Commit messages` checks run on every PR, but they are
deliberately **not required status checks on `main`**: on 2027-01-01
the human owner decided not to make them required, because branch protection
is unavailable on this private repo's free plan (see
[`docs/verification/branch-protection.md`](docs/verification/branch-protection.md)).
This is a settled decision, not a pending action. The
required-status-check portion of issue #62 AC-3 is **waived** by that
decision: the PR-title failure behaviour is implemented and tested, but
no evidence of required status checks on `main` is expected or required
while the waiver stands. A failing check therefore does not block
merging mechanically. Treat a failing check as blocking anyway — do not
merge a PR with a failing `PR title` or `Commit messages` check.

To reverse that decision: upgrade to GitHub Pro (or make the repo
public), apply the ready-to-apply payload with
`gh api --method PUT repos/andyhorn/alpaca/branches/main/protection --input docs/verification/branch-protection.json`,
then confirm with `scripts/verify-branch-protection.sh` (or
`gh api repos/andyhorn/alpaca/branches/main/protection`) and record the
successful output in
[`docs/verification/branch-protection.md`](docs/verification/branch-protection.md).
Only then should this document describe the checks as required.

### Fixing a rejected commit

If the hook or CI rejects a commit, amend the last commit:

```bash
git commit --amend -m 'fix: describe the change'
```

To reword an earlier commit, use an interactive rebase:

```bash
git rebase -i <base-commit>
```

Then push again. Do not rely on squash merging to fix non-conforming
commits: every commit in the PR is checked, not only the PR title.

## Releases

[release-please](https://github.com/googleapis/release-please) reads the commits
on `main`, keeps a release PR open, and bumps the version in
`apps/alpaca_app/pubspec.yaml`. Never edit that version by hand, and keep the
`# x-release-please-version` comment on its line. Commits that touch any path in
the repo count toward a release. Release notes go to the root `CHANGELOG.md`.

| Commit | Release |
| --- | --- |
| `fix`, `perf`, `revert` | patch |
| `feat` | minor |
| `!` after the type, or a `BREAKING CHANGE:` footer (commit messages only) | major |
| `refactor`, `docs`, `test`, `build`, `ci`, `chore` | no release on their own |

The release workflow loads the release-please GitHub App credentials from
1Password (vault `alpaca`) using the `OP_SERVICE_ACCOUNT_TOKEN` repo secret.
Once that exists, merging the release PR creates a `vX.Y.Z` tag. Nothing is
deployed from CI: the iOS app is built and installed locally from Xcode.
release-please runs as a GitHub App, because a PR created with the default
`GITHUB_TOKEN` does not start other workflows, such as the PR title check. The app must be
installed on this repo with read and write access to Contents, Pull requests
and Issues. Its credentials live in the 1Password item `alpaca/release-please`:
the `client_id` field and the `alpaca-release-please.private-key.pem` file.

A release rewrites the pubspec version without a `+build` suffix. Set the build
number locally in Xcode when installing.

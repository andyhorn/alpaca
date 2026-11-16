# Contributing

## Pull request titles

Once the repo settings in issue #3 are applied, squash merging is the only
merge method and the PR title becomes the commit message on `main`. The
`PR title` check enforces
[Conventional Commits](https://www.conventionalcommits.org):

```
<type>(<optional scope>): <description>
```

Allowed types: `feat`, `fix`, `perf`, `refactor`, `docs`, `test`, `build`, `ci`,
`chore`, `revert`. Example: `feat(chat): stop a generation in progress`.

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
| `!` after the type, or a `BREAKING CHANGE:` footer | major |
| `refactor`, `docs`, `test`, `build`, `ci`, `chore` | no release on their own |

Once the `RELEASE_PLEASE_TOKEN` and `FIREBASE_SERVICE_ACCOUNT` secrets exist,
merging the release PR creates a `vX.Y.Z` tag. The tag starts the `Deploy web`
workflow, which builds the web app with WebAssembly and deploys it to Firebase
Hosting. `RELEASE_PLEASE_TOKEN` must be a PAT or GitHub App token, because a tag
pushed with the default `GITHUB_TOKEN` does not start other workflows.

A release rewrites the pubspec version without a `+build` suffix; iOS build
numbers will come from CI when iOS work starts.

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
the repo count toward a release.

| Commit | Release |
| --- | --- |
| `fix`, `perf`, `revert` | patch |
| `feat` | minor |
| `!` after the type, or a `BREAKING CHANGE:` footer | major |
| `refactor`, `docs`, `test`, `build`, `ci`, `chore` | no release on their own |

Once the `RELEASE_PLEASE_TOKEN` and `FIREBASE_SERVICE_ACCOUNT` secrets exist,
merging the release PR tags the release and deploys the web build to Firebase
Hosting. A release rewrites the pubspec version without a `+build` suffix; iOS
build numbers will come from CI when iOS work starts.

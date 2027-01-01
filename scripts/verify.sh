#!/usr/bin/env bash
# Analyze the workspace and test every package in it.
set -euo pipefail

cd "$(dirname "$0")/.."

# Conventional Commits enforcement (issue #62): validator, hook, range
# checker, PR-title path, and release-please breaking-change evidence.
# These run before the Flutter checks so a non-conforming commit fails
# verification even when --no-verify was used locally.
tests/verify-conventional-commits.sh
scripts/verify-release-please-breaking.sh
# Offline self-test of the branch-protection gate's response validation
# (the live API check itself needs admin access and is not run here).
scripts/verify-branch-protection.sh --self-test
# Check the real commits on the current branch (not only the synthetic
# fixtures above): a bad --no-verify commit in this repo fails here.
scripts/check-current-branch-commits.sh

flutter pub get
flutter analyze
very_good test --recursive

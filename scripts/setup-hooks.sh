#!/usr/bin/env bash
# Install the local git hooks from .githooks/ (commit-msg Conventional
# Commits check). Run once after cloning:
#   scripts/setup-hooks.sh
set -euo pipefail

cd "$(dirname "$0")/.."

chmod +x .githooks/commit-msg scripts/check-conventional-commit.sh scripts/check-commit-range.sh
git config core.hooksPath .githooks
echo "Set core.hooksPath to .githooks (commit-msg hook installed)."

#!/usr/bin/env bash
# Check the commits on the current branch (HEAD) with
# scripts/check-commit-range.sh, so ./scripts/verify.sh fails on a
# non-conforming commit even when it was made with --no-verify locally.
# The synthetic fixtures in tests/verify-conventional-commits.sh prove the
# range checker works; this script applies it to the real branch.
#
# Base resolution, in order:
#   1. origin/main (the remote default branch)
#   2. main (the local default branch)
#   3. no default branch ref: check every commit reachable from HEAD
#      (git rev-list --root HEAD)
#
# An empty range (HEAD == base) passes with "no commits to check". An
# unresolvable base or range fails loudly, never silently.
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
range_checker="$repo_root/scripts/check-commit-range.sh"

if [[ ! -x "$range_checker" ]]; then
  echo "error: range checker not found or not executable: $range_checker" >&2
  exit 2
fi

if ! git -C "$repo_root" rev-parse --git-dir >/dev/null 2>&1; then
  echo "error: not inside a git repository: $repo_root" >&2
  exit 1
fi

if git -C "$repo_root" rev-parse --verify --quiet origin/main >/dev/null 2>&1; then
  base="origin/main"
elif git -C "$repo_root" rev-parse --verify --quiet main >/dev/null 2>&1; then
  base="main"
else
  echo "no default branch ref found; checking all commits reachable from HEAD"
  exec "$range_checker" --root HEAD
fi

echo "checking commits in $base..HEAD"
exec "$range_checker" "$base..HEAD"

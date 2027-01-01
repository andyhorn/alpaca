#!/usr/bin/env bash
# Validate every commit in a git range with scripts/check-conventional-commit.sh.
#
# Usage:
#   scripts/check-commit-range.sh <range>        # e.g. origin/main..HEAD or <base-sha>..<head-sha>
#   scripts/check-commit-range.sh --root <ref>   # every commit reachable from <ref>, including root commits
#
# Every commit in the range is checked, not only the tip. All failures are
# reported (SHA and subject) and the script exits 1 if any commit fails.
# An unresolvable range is an error, never a silent pass. An empty range
# (no commits, e.g. base == head) logs "no commits to check" and exits 0.
#
# The only exemption is a real merge commit: a commit with two or more
# parents whose subject starts with "Merge ". A single-parent commit with a
# "Merge ..." subject is validated like any other commit.
set -euo pipefail

if [[ $# -eq 2 && "$1" == "--root" ]]; then
  root_ref="$2"
  rev_list_args=(--root "$root_ref")
  range="--root $root_ref"
elif [[ $# -eq 1 ]]; then
  range="$1"
  rev_list_args=("$range")
else
  echo "usage: $0 <range> | $0 --root <ref>" >&2
  exit 2
fi

script_dir="$(cd "$(dirname "$0")" && pwd)"
repo_root="$(cd "$script_dir/.." && pwd)"
validator="$repo_root/scripts/check-conventional-commit.sh"

if [[ ! -x "$validator" ]]; then
  echo "error: validator not found or not executable: $validator" >&2
  exit 2
fi

# Resolve the range first: an unresolvable range must fail loudly.
if ! commit_lines="$(git rev-list --reverse --parents "${rev_list_args[@]}" 2>&1)"; then
  echo "error: cannot resolve commit range '$range': $commit_lines" >&2
  exit 1
fi

if [[ -z "${commit_lines//[[:space:]]/}" ]]; then
  echo "no commits to check"
  exit 0
fi

failed=0
while IFS= read -r line; do
  [[ -z "$line" ]] && continue
  # First field is the commit SHA; the remaining fields are its parents.
  sha="${line%% *}"
  rest="${line#* }"
  if [[ "$rest" == "$line" ]]; then
    parent_count=0
  else
    parent_count="$(printf '%s' "$rest" | wc -w | tr -d ' ')"
  fi

  subject="$(git log -1 --format=%s "$sha")"

  if [[ "$parent_count" -ge 2 && "$subject" == Merge\ * ]]; then
    echo "skip $sha (merge commit): $subject"
    continue
  fi

  if ! validator_output="$(git log -1 --format=%B "$sha" | "$validator" 2>&1)"; then
    echo "FAIL $sha: $subject"
    printf '%s\n' "$validator_output" | sed 's/^/  /'
    failed=1
  fi
done <<< "$commit_lines"

if [[ "$failed" -ne 0 ]]; then
  echo "error: one or more commits in '$range' are not Conventional Commits" >&2
  exit 1
fi

echo "all commits in '$range' are Conventional Commits"
exit 0

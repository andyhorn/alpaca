#!/usr/bin/env bash
# Verify (AC-4) that both breaking-change forms are accepted by the shared
# validator AND that release-please itself computes a major bump from them.
#
# This script does not take the recorded evidence on trust: it re-runs the
# dry-run (dry-run-release-please.mjs) against the pinned release-please
# library in tools/release-please and asserts on the dry-run's own output
# (both breaking forms parsed as breaking=true, next version 1.2.3 -> 2.0.0).
# It also checks the fixture, the validator acceptance of both forms, and
# that docs/verification/release-please-breaking-changes.md records the
# fixture hash, the dry-run command, and the major bump.
#
# The dry-run needs node and, on first run only, network access to install
# the pinned library with `npm ci` (see tools/release-please/package.json
# and package-lock.json). After that it runs offline. If node is missing
# this script fails loudly rather than passing on stale evidence.
set -euo pipefail

cd "$(dirname "$0")/.."
repo_root="$(pwd)"
validator="$repo_root/scripts/check-conventional-commit.sh"
fixture="$repo_root/tests/fixtures/release-please/breaking-changes.log"
evidence="$repo_root/docs/verification/release-please-breaking-changes.md"
dry_run="$repo_root/dry-run-release-please.mjs"

fail() { echo "FAIL - $1" >&2; exit 1; }

[[ -f "$fixture" ]] || fail "fixture missing: $fixture"
[[ -f "$evidence" ]] || fail "evidence missing: $evidence"
[[ -f "$dry_run" ]] || fail "dry-run script missing: $dry_run"
command -v node >/dev/null 2>&1 || fail "node not found; cannot re-run the release-please dry-run"

# The fixture must contain both breaking forms and a non-breaking control.
grep -qxF 'feat(api)!: drop v1 endpoints' "$fixture" || fail "fixture missing 'feat(api)!:' breaking form"
grep -q '^BREAKING CHANGE:' "$fixture" || fail "fixture missing 'BREAKING CHANGE:' footer"
grep -qxF 'fix: correct a typo in the README' "$fixture" || fail "fixture missing non-breaking control"
# The BREAKING CHANGE footer must belong to the 'fix: handle null' commit,
# i.e. appear in the same '---'-separated block as that subject.
awk '/^---$/{n++} /^fix: handle null$/{found=n} /^BREAKING CHANGE:/{if (n==found) ok=1} END{exit !ok}' "$fixture" \
  || fail "fixture: 'BREAKING CHANGE:' footer is not in the 'fix: handle null' block"

# Both breaking forms (and the control) must be accepted by the validator.
printf 'feat(api)!: drop v1 endpoints\n' | "$validator" || fail "validator rejects 'feat(api)!:' form"
printf 'fix: handle null\n\nBREAKING CHANGE: the v1 API is removed; clients must use v2.\n' | "$validator" \
  || fail "validator rejects 'BREAKING CHANGE:' footer form"
printf 'fix: correct a typo in the README\n' | "$validator" || fail "validator rejects non-breaking control"

# Title side (AC-4 scope): the '!' form is accepted by --title validation;
# a 'BREAKING CHANGE:' footer is commit-message-only and --title rejects it.
printf 'feat(api)!: drop v1 endpoints\n' | "$validator" --title || fail "title validator rejects 'feat(api)!:' form"
printf 'feat!: drop v1 endpoints\n' | "$validator" --title || fail "title validator rejects 'feat!:' form"
if printf 'fix: handle null\n\nBREAKING CHANGE: the v1 API is removed\n' | "$validator" --title >/dev/null 2>&1; then
  fail "title validator accepts a 'BREAKING CHANGE:' footer (must be commit-message-only)"
fi

# Re-run the dry-run against the pinned release-please library and assert on
# its output: both breaking forms must parse as breaking=true and the next
# version must be a major bump. This is the AC-4 proof; the evidence file
# below is only a record of a run like this one.
dry_run_output="$(node "$dry_run")" || fail "release-please dry-run failed"
printf '%s\n' "$dry_run_output"
grep -q '^feat(api): drop v1 endpoints breaking=true$' <<< "$dry_run_output" \
  || fail "dry-run: 'feat(api)!:' form did not parse as breaking=true"
grep -q '^fix: handle null breaking=true$' <<< "$dry_run_output" \
  || fail "dry-run: 'BREAKING CHANGE:' footer form did not parse as breaking=true"
grep -q '^fix: correct a typo in the README breaking=false$' <<< "$dry_run_output" \
  || fail "dry-run: non-breaking control did not parse as breaking=false"
grep -q '^=== next version: 1\.2\.3 -> 2\.0\.0 ===$' <<< "$dry_run_output" \
  || fail "dry-run: next version is not the major bump 1.2.3 -> 2.0.0"

# The evidence must record the fixture hash, the dry-run command, and a
# major bump (1.2.3 -> 2.0.0).
expected_hash="$(shasum -a 256 "$fixture" | awk '{print $1}')"
grep -q "$expected_hash" "$evidence" || fail "evidence does not record the fixture hash ($expected_hash)"
grep -q 'release-please' "$evidence" || fail "evidence does not record the dry-run command"
grep -q '1\.2\.3 -> 2\.0\.0' "$evidence" || fail "evidence does not record the major bump 1.2.3 -> 2.0.0"

echo "verify-release-please-breaking: all checks passed"

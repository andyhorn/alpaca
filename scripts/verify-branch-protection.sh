#!/usr/bin/env bash
# Verify (AC-3) that the 'PR title' and 'Commit messages' checks are required
# status checks on main, by querying the GitHub branch-protection API.
#
# This is a live check: it needs `gh` authenticated with a token that can
# read branch protection (admin scope). It is intentionally NOT run by
# ./scripts/verify.sh, which must pass offline in a fresh clone. Run it
# manually after enabling branch protection (see
# docs/verification/branch-protection.md):
#
#   scripts/verify-branch-protection.sh
#
# Exit 0 only when the API returns a successful response whose
# required_status_checks.contexts contains exactly 'PR title' and
# 'Commit messages' (strict mode on). A 403 (private repo on the free plan)
# or any other failure exits 1: AC-3 is not satisfied until this passes.
#
# Offline self-test (no network, no gh): the response-shape validation is
# exercised against recorded fixtures in tests/fixtures/branch-protection/,
# so a future change to the expected contexts or strictness is caught by
# ./scripts/verify.sh even while the live API is unavailable:
#
#   scripts/verify-branch-protection.sh --self-test
#
# The self-test also proves the ready-to-apply payload in
# docs/verification/branch-protection.json passes the same validation, and
# that the expected contexts are exactly the job names of the workflows
# that define them (.github/workflows/pr-title.yml and
# .github/workflows/commit-messages.yml). The payload is the single
# definition of the required configuration: the live check validates the
# API response against the same rules, and the human applies the payload
# with `gh api --method PUT ... --input docs/verification/branch-protection.json`
# (see docs/verification/branch-protection.md). The self-test also proves
# the deferral decision (2027-01-01: the checks are deliberately not
# required) is recorded consistently in the evidence doc, CONTRIBUTING.md,
# and AGENTS.md, and that the waiver of the required-status-check portion
# of AC-3 is recorded consistently in all three documents.
set -euo pipefail

repo="${GH_REPO:-andyhorn/alpaca}"
branch="${GH_BRANCH:-main}"

# validate_protection <json> -- exit 0 only when the response shows exactly
# the two required contexts with strict mode on.
validate_protection() {
  python3 - "$1" <<'PY'
import json, sys

try:
    data = json.loads(sys.argv[1])
except json.JSONDecodeError:
    print("FAIL - branch protection response is not valid JSON", file=sys.stderr)
    sys.exit(1)

checks = data.get("required_status_checks")
if not isinstance(checks, dict):
    print("FAIL - response has no required_status_checks object", file=sys.stderr)
    sys.exit(1)

contexts = checks.get("contexts")
if not isinstance(contexts, list):
    print("FAIL - required_status_checks.contexts is missing or not a list", file=sys.stderr)
    sys.exit(1)

expected = {"PR title", "Commit messages"}
if set(contexts) != expected:
    print(f"FAIL - required_status_checks.contexts is {sorted(contexts)}, expected exactly {sorted(expected)}", file=sys.stderr)
    sys.exit(1)

if checks.get("strict") is not True:
    print("FAIL - required_status_checks.strict is not true", file=sys.stderr)
    sys.exit(1)

print(f"ok - required_status_checks.contexts is exactly {sorted(contexts)} (strict: true)")
PY
}

if [[ "${1:-}" == "--self-test" ]]; then
  script_dir="$(cd "$(dirname "$0")" && pwd)"
  fixture_dir="$script_dir/../tests/fixtures/branch-protection"
  failures=0
  for fixture in "$fixture_dir"/*.json; do
    [[ -f "$fixture" ]] || continue
    name="$(basename "$fixture" .json)"
    case "$name" in
      good-*) expect=0 ;;
      *) expect=1 ;;
    esac
    if validate_protection "$(cat "$fixture")" >/dev/null 2>&1; then
      rc=0
    else
      rc=1
    fi
    if [[ "$rc" -eq "$expect" ]]; then
      echo "ok - self-test fixture $name (exit $rc as expected)"
    else
      echo "FAIL - self-test fixture $name: exit $rc, expected $expect" >&2
      failures=$((failures + 1))
    fi
  done
  if [[ "$failures" -ne 0 ]]; then
    echo "verify-branch-protection --self-test: $failures failure(s)" >&2
    exit 1
  fi

  # The ready-to-apply payload must pass the same validation as a live
  # response, so the human's one-command apply cannot silently install a
  # configuration the gate would reject.
  payload="$script_dir/../docs/verification/branch-protection.json"
  if [[ ! -f "$payload" ]]; then
    echo "FAIL - ready-to-apply payload missing: $payload" >&2
    exit 1
  fi
  if ! validate_protection "$(cat "$payload")"; then
    echo "FAIL - ready-to-apply payload $payload does not satisfy the gate" >&2
    exit 1
  fi
  echo "ok - ready-to-apply payload docs/verification/branch-protection.json passes the gate"

  # The expected contexts must be exactly the job names of the workflows
  # that define them, so a renamed job cannot leave the gate expecting a
  # context GitHub will never report.
  for pair in "pr-title.yml:PR title" "commit-messages.yml:Commit messages"; do
    workflow="${pair%%:*}"
    expected_name="${pair#*:}"
    if ! grep -qE "^[[:space:]]*name:[[:space:]]*${expected_name// /\\ }[[:space:]]*$" \
        "$script_dir/../.github/workflows/$workflow"; then
      echo "FAIL - .github/workflows/$workflow has no job named '$expected_name'" >&2
      exit 1
    fi
    echo "ok - .github/workflows/$workflow defines job '$expected_name'"
  done

  # The deferral is a recorded human decision (2027-01-01), not a pending
  # gap: this document, CONTRIBUTING.md, and AGENTS.md must all state that
  # the checks are deliberately not required, so the docs cannot drift back
  # to implying they are required or merely awaiting an action.
  if grep -q 'Decision: not required for now' \
      "$script_dir/../docs/verification/branch-protection.md" \
     && grep -q 'human owner decided not to make them required' \
        "$script_dir/../CONTRIBUTING.md" \
     && grep -q 'human decision, 2027-01-01' "$script_dir/../AGENTS.md"; then
    echo "ok - deferral of required status checks is recorded as a human decision"
  else
    echo "FAIL - deferral of required status checks is not recorded consistently" >&2
    exit 1
  fi

  # The waiver of the required-status-check portion of AC-3 is a recorded
  # human decision too: all three documents must state it, so the waiver
  # cannot be dropped silently while the checks stay non-required.
  if grep -q 'required-status-check portion of AC-3 is \*\*waived\*\*' \
      "$script_dir/../docs/verification/branch-protection.md" \
     && grep -q 'required-status-check portion of issue #62 AC-3 is \*\*waived\*\*' \
        "$script_dir/../CONTRIBUTING.md" \
     && grep -q 'required-status-check portion of issue #62 AC-3 is \*\*waived\*\*' \
        "$script_dir/../AGENTS.md"; then
    echo "ok - waiver of the required-status-check portion of AC-3 is recorded consistently"
  else
    echo "FAIL - waiver of the required-status-check portion of AC-3 is not recorded consistently" >&2
    exit 1
  fi

  echo "verify-branch-protection --self-test: all fixtures passed"
  exit 0
fi

if ! command -v gh >/dev/null 2>&1; then
  echo "FAIL - gh CLI not found; cannot verify branch protection" >&2
  exit 1
fi

if ! protection="$(gh api "repos/$repo/branches/$branch/protection" 2>&1)"; then
  echo "FAIL - branch protection API request failed for $repo ($branch):" >&2
  printf '%s\n' "$protection" >&2
  echo "AC-3 is NOT satisfied: the 'PR title' and 'Commit messages' checks" >&2
  echo "are not confirmed as required status checks on $branch." >&2
  exit 1
fi

if ! validate_protection "$protection"; then
  echo "AC-3 is NOT satisfied: required status checks on $branch do not match." >&2
  exit 1
fi

echo "verify-branch-protection: all checks passed"

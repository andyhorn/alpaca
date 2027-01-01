#!/usr/bin/env bash
# Automated tests for Conventional Commits enforcement (issue #62).
# Covers the single-message validator, the local commit-msg hook, the
# commit-range checker (including --no-verify and merge-commit cases), and
# the PR-title (--title) path. No live PRs are needed.
set -uo pipefail

cd "$(dirname "$0")/.."
repo_root="$(pwd)"
validator="$repo_root/scripts/check-conventional-commit.sh"
range_checker="$repo_root/scripts/check-commit-range.sh"

failures=0
pass() { echo "ok - $1"; }
fail() { echo "FAIL - $1" >&2; failures=$((failures + 1)); }

# expect_ok <label> <args...>  -- stdin is supplied by the caller via a pipe.
# expect_bad <label> <args...>
expect_ok() {
  local label="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$label"; else fail "$label (expected success)"; fi
}
expect_bad() {
  local label="$1"; shift
  if "$@" >/dev/null 2>&1; then fail "$label (expected failure)"; else pass "$label"; fi
}

# --- Single-message validator: good ---
expect_ok "validator accepts 'fix: ...'" bash -c "printf 'fix: handle null\n' | '$validator'"
expect_ok "validator accepts 'feat(scope): ...'" bash -c "printf 'feat(chat): stop a generation in progress\n' | '$validator'"
expect_ok "validator accepts 'feat!: ...'" bash -c "printf 'feat!: drop v1 endpoints\n' | '$validator'"
expect_ok "validator accepts 'feat(scope)!: ...'" bash -c "printf 'feat(api)!: drop v1 endpoints\n' | '$validator'"
expect_ok "validator accepts BREAKING CHANGE footer" bash -c "printf 'fix: x\n\nBREAKING CHANGE: y\n' | '$validator'"
expect_ok "validator accepts body" bash -c "printf 'fix: x\n\nbody text\n' | '$validator'"
tmp_msg="$(mktemp)"
printf 'fix: from file\n' > "$tmp_msg"
if "$validator" "$tmp_msg" >/dev/null 2>&1; then pass "validator accepts message from a file"; else fail "validator accepts message from a file"; fi
rm -f "$tmp_msg"

# --- Single-message validator: bad ---
expect_bad "validator rejects 'update stuff'" bash -c "printf 'update stuff\n' | '$validator'"
expect_bad "validator rejects unknown type" bash -c "printf 'unknown: x\n' | '$validator'"
expect_bad "validator rejects missing description" bash -c "printf 'fix:\n' | '$validator'"
expect_bad "validator rejects blank description" bash -c "printf 'fix: \n' | '$validator'"
expect_bad "validator rejects empty scope" bash -c "printf 'fix(): x\n' | '$validator'"
expect_bad "validator rejects empty message" bash -c "printf '' | '$validator'"
expect_bad "validator rejects missing colon" bash -c "printf 'fix x\n' | '$validator'"

# --- PR-title path (--title): good and bad ---
expect_ok "title accepts 'feat(chat): ...'" bash -c "printf 'feat(chat): stop a generation in progress\n' | '$validator' --title"
expect_ok "title accepts breaking 'feat!: ...'" bash -c "printf 'feat!: drop v1 endpoints\n' | '$validator' --title"
expect_ok "title accepts breaking 'feat(scope)!: ...'" bash -c "printf 'feat(api)!: drop v1 endpoints\n' | '$validator' --title"
expect_bad "title rejects 'update stuff'" bash -c "printf 'update stuff\n' | '$validator' --title"
expect_bad "title rejects unknown type" bash -c "printf 'unknown: x\n' | '$validator' --title"
expect_bad "title rejects multi-line input" bash -c "printf 'fix: x\nsecond line\n' | '$validator' --title"
# AC-4: the '!' form is the breaking-change form accepted by PR-title
# validation; a 'BREAKING CHANGE:' footer is commit-message-only (PR titles
# are single-line and cannot carry a footer), so --title rejects it.
expect_bad "title rejects a 'BREAKING CHANGE:' footer" bash -c "printf 'fix: handle null\n\nBREAKING CHANGE: the v1 API is removed\n' | '$validator' --title"
expect_bad "title rejects a single-line 'BREAKING CHANGE:' footer" bash -c "printf 'BREAKING CHANGE: the v1 API is removed\n' | '$validator' --title"
expect_ok "commit message accepts a 'BREAKING CHANGE:' footer" bash -c "printf 'fix: handle null\n\nBREAKING CHANGE: the v1 API is removed\n' | '$validator'"

# --- Local commit-msg hook in a temp repo ---
hook_repo="$(mktemp -d)"
trap 'rm -rf "$hook_repo" "$range_repo"' EXIT
(
  cd "$hook_repo"
  git init -q -b main
  git config user.email test@example.com
  git config user.name Test
  git config core.hooksPath "$repo_root/.githooks"
  echo one > file.txt
  git add file.txt
  if git commit -q -m 'update stuff' >/dev/null 2>&1; then
    echo "FAIL - hook accepted a bad commit" >&2; exit 1
  fi
  if git commit -q -m 'fix: handle null' >/dev/null 2>&1; then
    echo "ok - hook accepts a good commit"
  else
    echo "FAIL - hook rejected a good commit" >&2; exit 1
  fi
) || failures=$((failures + 1))

# --- Commit-range checker in a temp repo ---
range_repo="$(mktemp -d)"
(
  cd "$range_repo"
  git init -q -b main
  git config user.email test@example.com
  git config user.name Test
  echo one > file.txt; git add file.txt
  git commit -q -m 'feat: initial commit'
  echo two >> file.txt; git add file.txt
  git commit -q -m 'fix: handle null'
  echo three >> file.txt; git add file.txt
  git commit -q -m 'docs: note the change'
  # Good commits pass.
  if "$range_checker" HEAD~2..HEAD >/dev/null 2>&1; then
    echo "ok - range checker accepts good commits"
  else
    echo "FAIL - range checker rejected good commits" >&2; exit 1
  fi
  # A bad commit made with --no-verify still fails the range check.
  echo four >> file.txt; git add file.txt
  git commit -q --no-verify -m 'update stuff'
  if "$range_checker" HEAD~1..HEAD >/dev/null 2>&1; then
    echo "FAIL - range checker accepted a --no-verify bad commit" >&2; exit 1
  else
    echo "ok - range checker rejects a --no-verify bad commit"
  fi
  # Repair the bad commit so later range checks exercise only the merge logic.
  git commit -q --amend -m 'fix: repair the bad commit'
  # Empty range passes.
  if "$range_checker" HEAD..HEAD >/dev/null 2>&1; then
    echo "ok - range checker accepts an empty range"
  else
    echo "FAIL - range checker rejected an empty range" >&2; exit 1
  fi
  # Unresolvable range fails loudly.
  if "$range_checker" bogus..HEAD >/dev/null 2>&1; then
    echo "FAIL - range checker silently passed an unresolvable range" >&2; exit 1
  else
    echo "ok - range checker fails on an unresolvable range"
  fi
  # A real merge commit (2 parents, 'Merge ' subject) is skipped.
  git checkout -q -b feature
  echo feature > feature.txt; git add feature.txt
  git commit -q -m 'feat: feature work'
  git checkout -q main
  echo main >> file.txt; git add file.txt
  git commit -q -m 'fix: main work'
  git merge -q --no-ff feature -m 'Merge branch feature' >/dev/null 2>&1
  if "$range_checker" HEAD~3..HEAD >/dev/null 2>&1; then
    echo "ok - range checker skips a real merge commit"
  else
    echo "FAIL - range checker rejected a real merge commit" >&2; exit 1
  fi
  # A single-parent commit with a 'Merge ...' subject is validated and fails.
  echo five >> file.txt; git add file.txt
  git commit -q --no-verify -m 'Merge branch feature'
  if "$range_checker" HEAD~1..HEAD >/dev/null 2>&1; then
    echo "FAIL - range checker skipped a single-parent 'Merge ...' commit" >&2; exit 1
  else
    echo "ok - range checker rejects a single-parent 'Merge ...' commit"
  fi
) || failures=$((failures + 1))

# --- Current-branch checker: the real branch, not only fixtures ---
# scripts/check-current-branch-commits.sh (run by ./scripts/verify.sh) must
# fail on a bad --no-verify commit in the actual repo, and pass once it is
# amended. Exercise it in a temp repo with a local 'main' base (no origin).
current_branch_repo="$(mktemp -d)"
(
  cd "$current_branch_repo"
  git init -q -b main
  git config user.email test@example.com
  git config user.name Test
  mkdir -p scripts config/conventional-commits
  cp "$repo_root/scripts/check-conventional-commit.sh" \
     "$repo_root/scripts/check-commit-range.sh" \
     "$repo_root/scripts/check-current-branch-commits.sh" scripts/
  cp "$repo_root/config/conventional-commits/types.txt" config/conventional-commits/
  chmod +x scripts/*.sh
  echo one > file.txt; git add file.txt
  git commit -q -m 'feat: initial commit'
  # Work on a feature branch, as in a real PR: base..HEAD must cover it.
  git checkout -q -b feature
  echo two >> file.txt; git add file.txt
  git commit -q --no-verify -m 'update stuff'
  if scripts/check-current-branch-commits.sh >/dev/null 2>&1; then
    echo "FAIL - current-branch check accepted a --no-verify bad commit" >&2; exit 1
  fi
  echo "ok - current-branch check rejects a --no-verify bad commit"
  git commit -q --amend -m 'fix: repair the bad commit'
  if scripts/check-current-branch-commits.sh >/dev/null 2>&1; then
    echo "ok - current-branch check accepts the amended commit"
  else
    echo "FAIL - current-branch check rejected the amended commit" >&2; exit 1
  fi
  # No default branch ref at all: falls back to checking all commits from HEAD.
  git branch -q -D main
  if scripts/check-current-branch-commits.sh >/dev/null 2>&1; then
    echo "ok - current-branch check falls back to --root when no default branch exists"
  else
    echo "FAIL - current-branch check failed with no default branch ref" >&2; exit 1
  fi
) || failures=$((failures + 1))
rm -rf "$current_branch_repo"

# --- Guards: docs must not overclaim (AC-3 / AC-4 review findings) ---
# The checks are deliberately not required status checks on main (human
# decision, 2027-01-01), so CONTRIBUTING.md and AGENTS.md must not assert
# (present tense) that they are required status checks on main. Future/
# conditional mentions ("until ... are added as required ...") and negated
# mentions ("not required") are fine.
if grep -nE 'are required status checks on|is a required status check on' \
   CONTRIBUTING.md AGENTS.md | grep -v 'not required' >/dev/null 2>&1; then
  fail "docs do not assert checks are required status checks on main"
else
  pass "docs do not assert checks are required status checks on main"
fi
# The BREAKING CHANGE: footer is commit-message-only; docs must not claim it
# is accepted by PR-title validation.
if grep -nE 'BREAKING CHANGE.*(accepted by|PR-title validation)|both forms are accepted by (the )?commit and PR-title|both forms are accepted by commit and PR-title' \
   CONTRIBUTING.md AGENTS.md >/dev/null 2>&1; then
  fail "docs do not claim the BREAKING CHANGE: footer is accepted by PR-title validation"
else
  pass "docs do not claim the BREAKING CHANGE: footer is accepted by PR-title validation"
fi
# The branch-protection evidence must record the 403 and the deferred status.
if grep -q '"status": "403"' docs/verification/branch-protection.md \
   && grep -qi 'deferred by human decision\|not required' docs/verification/branch-protection.md; then
  pass "branch-protection evidence records the 403 and deferred status"
else
  fail "branch-protection evidence records the 403 and deferred status"
fi
# The deferral is a recorded human decision (2027-01-01), not a pending gap:
# CONTRIBUTING.md, AGENTS.md and the evidence doc must all say so, so the
# docs cannot drift back to implying the checks are required or merely
# awaiting an action. (The same check is also in
# scripts/verify-branch-protection.sh --self-test, which ./scripts/verify.sh
# runs directly.)
if grep -q 'human owner decided not to make them required' CONTRIBUTING.md \
   && grep -q 'human decision, 2027-01-01' AGENTS.md \
   && grep -q 'Decision: not required for now' docs/verification/branch-protection.md; then
  pass "deferral of required status checks is recorded as a human decision"
else
  fail "deferral of required status checks is recorded as a human decision"
fi
# The waiver of the required-status-check portion of AC-3 is a recorded
# human decision too: all three documents must state it, so the waiver
# cannot be dropped silently while the checks stay non-required. (The same
# check is also in scripts/verify-branch-protection.sh --self-test.)
if grep -q 'required-status-check portion of AC-3 is \*\*waived\*\*' docs/verification/branch-protection.md \
   && grep -q 'required-status-check portion of issue #62 AC-3 is \*\*waived\*\*' CONTRIBUTING.md \
   && grep -q 'required-status-check portion of issue #62 AC-3 is \*\*waived\*\*' AGENTS.md; then
  pass "waiver of the required-status-check portion of AC-3 is recorded consistently"
else
  fail "waiver of the required-status-check portion of AC-3 is recorded consistently"
fi
# The release-please fixture must not be swallowed by the '*.log' ignore
# rule: a fresh clone without it fails verify-release-please-breaking.sh.
if git check-ignore -q tests/fixtures/release-please/breaking-changes.log; then
  fail "release-please fixture is not git-ignored"
else
  pass "release-please fixture is not git-ignored"
fi
# The live branch-protection gate must exist, be executable, and fail
# (not silently pass) when the API is unavailable. The live run is
# deliberately not part of ./scripts/verify.sh (offline), so exercise it
# here with a stub `gh` that returns the recorded 403.
if [[ -x scripts/verify-branch-protection.sh ]]; then
  stub_bin="$(mktemp -d)"
  printf '#!/usr/bin/env bash\necho "{\\"message\\": \\"Upgrade to GitHub Pro or make this repository public to enable this feature.\\", \\"status\\": \\"403\\"}" >&2\nexit 1\n' > "$stub_bin/gh"
  chmod +x "$stub_bin/gh"
  if PATH="$stub_bin:$PATH" scripts/verify-branch-protection.sh >/dev/null 2>&1; then
    fail "branch-protection gate fails when the API returns 403"
  else
    pass "branch-protection gate fails when the API returns 403"
  fi
  rm -rf "$stub_bin"
  # The offline self-test (run by ./scripts/verify.sh) must pass against
  # the recorded fixtures, proving the gate accepts only the required
  # configuration while the live API is unavailable.
  if scripts/verify-branch-protection.sh --self-test >/dev/null 2>&1; then
    pass "branch-protection gate self-test passes against fixtures"
  else
    fail "branch-protection gate self-test passes against fixtures"
  fi
else
  fail "branch-protection gate exists and is executable"
fi

# --- Guards: no duplication of the type list, no amannn ---
if grep -rn 'amannn' .github/ scripts/ docs/ CONTRIBUTING.md AGENTS.md >/dev/null 2>&1 \
   || grep -rn 'amannn' tests/ --exclude=verify-conventional-commits.sh >/dev/null 2>&1; then
  fail "no amannn reference remains"
else
  pass "no amannn reference remains"
fi

# The full 10-type list must appear only in config/conventional-commits/types.txt.
# Check that no other file contains the whole ordered list (one type per line).
dup_found=0
while IFS= read -r candidate; do
  [[ "$candidate" == "./config/conventional-commits/types.txt" ]] && continue
  if grep -q '^feat$' "$candidate" && grep -q '^fix$' "$candidate" && grep -q '^perf$' "$candidate" \
     && grep -q '^refactor$' "$candidate" && grep -q '^docs$' "$candidate" && grep -q '^test$' "$candidate" \
     && grep -q '^build$' "$candidate" && grep -q '^ci$' "$candidate" && grep -q '^chore$' "$candidate" \
     && grep -q '^revert$' "$candidate"; then
    echo "FAIL - duplicate type list in $candidate" >&2
    dup_found=1
  fi
done < <(grep -rl '^feat$' --exclude-dir=.git . 2>/dev/null || true)
if [[ "$dup_found" -eq 0 ]]; then pass "type list defined only in config/conventional-commits/types.txt"; fi

# Workflows must not hardcode type literals.
if grep -rnE '^\s+(feat|fix|perf|refactor|docs|test|build|ci|chore|revert)\s*$' .github/workflows/ >/dev/null 2>&1; then
  fail "workflows contain no hardcoded type list"
else
  pass "workflows contain no hardcoded type list"
fi

# Every workflow that checks out the repo must grant contents: read, or
# actions/checkout fails (an explicit permissions block zeroes the rest).
# pr-title.yml previously declared only pull-requests: read.
for workflow in .github/workflows/*.yml; do
  if grep -q 'actions/checkout' "$workflow" && ! grep -qE '^[[:space:]]*contents:[[:space:]]*read[[:space:]]*$' "$workflow"; then
    fail "$workflow grants contents: read for actions/checkout"
  else
    pass "$workflow grants contents: read for actions/checkout"
  fi
done

if [[ "$failures" -ne 0 ]]; then
  echo "verify-conventional-commits: $failures failure(s)" >&2
  exit 1
fi
echo "verify-conventional-commits: all checks passed"

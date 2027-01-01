# Branch protection evidence (issue #62, AC-3)

**Status: deferred by human decision (2027-01-01).** The `PR title` and
`Commit messages` checks are implemented and run on every PR, but they are
deliberately **not required status checks on `main`**. The human owner
decided not to make them required: branch protection is unavailable on this
private repo's free plan, and no GitHub Pro upgrade or visibility change
was wanted. This is a settled decision, not a pending action — do not
describe the checks as required in `CONTRIBUTING.md` or `AGENTS.md`, and do
not treat this document as evidence that they are required. The
required-status-check portion of issue #62 AC-3 is **waived** by that
decision: the PR-title failure behaviour (the first half of AC-3) is
implemented and tested, but no evidence of required status checks on
`main` is expected or required while the waiver stands. A failing check
must still be treated as blocking by reviewers and agents (see
`CONTRIBUTING.md` and `AGENTS.md`); only the mechanical merge block is
absent.

The workflows are defined in `.github/workflows/pr-title.yml` (job name
`PR title`) and `.github/workflows/commit-messages.yml` (job name
`Commit messages`).

## Verification command

```bash
gh api repos/andyhorn/alpaca/branches/main/protection
```

Expected (once protection is enabled): `required_status_checks.contexts`
contains exactly `PR title` and `Commit messages` (strict mode on).

The same check is automated in `scripts/verify-branch-protection.sh`
(live, needs `gh` with admin scope; deliberately not run by
`./scripts/verify.sh`, which must pass offline). It exits 0 only when the
API returns a successful response with exactly those two contexts and
`strict: true`; a 403 or any mismatch exits 1. The live check is expected
to keep failing while the deferral decision stands — that failure is the
recorded state, not a broken gate.

The response-shape validation is also exercised offline by
`scripts/verify-branch-protection.sh --self-test`, which runs by
`./scripts/verify.sh` against recorded fixtures in
`tests/fixtures/branch-protection/` (a good response with exactly the two
contexts and `strict: true`, plus bad responses: missing `Commit messages`,
non-strict, an extra context, no `required_status_checks`, and the 403
error body). The self-test also proves the ready-to-apply payload in
[`branch-protection.json`](branch-protection.json) passes the same
validation and that the expected contexts are exactly the job names of
`.github/workflows/pr-title.yml` and `.github/workflows/commit-messages.yml`.
The self-test proves the gate accepts only the required configuration; it
does not prove the live repo has it — only the live run above does that.
The self-test additionally proves the deferral decision is recorded
consistently: this document, `CONTRIBUTING.md`, and `AGENTS.md` must all
state that the checks are deliberately not required, so the docs cannot
drift back to implying they are required or merely awaiting an action.
It also proves the waiver is recorded consistently: all three documents
must state that the required-status-check portion of AC-3 is waived by
the human decision, so the waiver cannot be dropped silently while the
checks stay non-required.

## Observed result

Re-run on 2027-01-01 (09:23 MST) against `andyhorn/alpaca` (private
repository, GitHub free plan), authenticated as `andyhorn` with `repo`
scope. The live gate was re-run the same day and still exits 1:

```text
$ scripts/verify-branch-protection.sh
FAIL - branch protection API request failed for andyhorn/alpaca (main):
{"message":"Upgrade to GitHub Pro or make this repository public to enable this feature.","documentation_url":"https://docs.github.com/rest/branches/branch-protection#get-branch-protection","status":"403"}gh: Upgrade to GitHub Pro or make this repository public to enable this feature. (HTTP 403)
AC-3 is NOT satisfied: the 'PR title' and 'Commit messages' checks
are not confirmed as required status checks on main.
```

The raw API response:

```json
{
  "message": "Upgrade to GitHub Pro or make this repository public to enable this feature.",
  "documentation_url": "https://docs.github.com/rest/branches/branch-protection#get-branch-protection",
  "status": "403"
}
```

The same 403 was returned for `gh api repos/andyhorn/alpaca/rulesets`:

```json
{
  "message": "Upgrade to GitHub Pro or make this repository public to enable this feature.",
  "documentation_url": "https://docs.github.com/rest/repos/rules#get-all-repository-rulesets",
  "status": "403"
}
```

The branch-protection and rulesets APIs are unavailable on this plan, so the
required status checks cannot be confirmed (or set) through the API. This is
a plan limitation, not an authentication problem: the token is valid and
has `repo` scope. The live repo also reports `protected: false` for `main`
(`gh api repos/andyhorn/alpaca/branches/main --jq '{name, protected}'`).

## Decision: not required for now

On 2027-01-01 the human owner decided to leave the `PR title` and
`Commit messages` checks as non-required for now: no GitHub Pro upgrade
and no change to the repository's visibility. AC-3's required-status-check
evidence is therefore deferred by decision, not merely blocked on a
pending action. The required-status-check portion of AC-3 is **waived**
by that decision: the PR-title failure behaviour (the first half of
AC-3) is implemented and tested, but no evidence of required status
checks on `main` is expected or required while the waiver stands. The
checks still run on every PR and a failing check must be treated as
blocking by reviewers and agents (see `CONTRIBUTING.md` and
`AGENTS.md`); only the mechanical merge block is absent.

## Reversing the decision (human-only)

Making the checks required is a human-only step: enabling branch
protection requires either a GitHub Pro upgrade or making the repository
public, neither of which an agent can do. If that decision is ever
reversed, apply the ready-to-apply payload (its contents are validated by
the offline self-test above) with one command:

```bash
gh api --method PUT repos/andyhorn/alpaca/branches/main/protection \
  --input docs/verification/branch-protection.json
```

Then:

1. Re-run the verification command above (or
   `scripts/verify-branch-protection.sh`) and replace the 403 output in this
   document with the successful response showing
   `required_status_checks.contexts` containing both contexts.
2. Only then update `CONTRIBUTING.md` and `AGENTS.md` to state that the
   checks are required status checks on `main` before merge.

Until then, the checks themselves are implemented and tested
(`tests/verify-conventional-commits.sh`), and a failing check must be
treated as blocking by reviewers and agents even though GitHub does not
enforce it mechanically.

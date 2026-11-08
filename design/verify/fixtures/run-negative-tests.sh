#!/usr/bin/env bash
# Runs both scripts on every fixture and a file lacking everything; exits non-zero if any
# expectation is not met. Run from anywhere.
set -uo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
run="$here/../run-verify.sh"
bad=0

expect() {
  local label="$1" want="$2"; shift 2
  local out status
  out="$("$run" "$@" 2>&1)"; status=$?
  echo "== $label (exit $status)"
  echo "$out" | node -e 'const r=JSON.parse(require("fs").readFileSync(0,"utf8"));for(const f of r.failures.slice(0,8))console.log("  FAIL: "+f);if(r.failures.length>8)console.log("  ... "+(r.failures.length-8)+" more");console.log("  counts: "+JSON.stringify(r.counts))'
  if [[ "$want" == clean && $status -ne 0 ]]; then echo "  UNEXPECTED: wanted zero failures"; bad=1; fi
  if [[ "$want" != clean && $status -eq 0 ]]; then echo "  UNEXPECTED: wanted failures"; bad=1; fi
  if [[ "$want" != clean ]]; then
    IFS='|' read -ra needles <<< "$want"
    for n in "${needles[@]}"; do
      grep -qF -- "$n" <<< "$out" || { echo "  MISSING expected failure containing: $n"; bad=1; }
    done
  fi
}

sub=(--subset-names "$here/subset.json")
dumps=(--dumps "$here/dumps.json" --overrides "$here/overrides-none.json")
expect "file-check clean" clean file-check "$here/clean.fig" "${sub[@]}"
expect "audit clean" clean audit "$here/clean.fig" "${dumps[@]}"
expect "audit bad" "strokeWeight is literal 1|fills/0/color is literal #ff0000|fills/0/color bound to color/surface, expected color/primary" audit "$here/audit-bad.fig" "${dumps[@]}"
expect "audit bad 2" "no explicit Dark mode|paddingLeft is literal 12|shadow 0 differs from elevation/level1|placeholder node named 'Frame'|variants of FixtureSet: dump has 2, file has 1" audit "$here/audit-bad-2.fig" "${dumps[@]}"
expect "file-check bad" "missing variable color/textPrimary|variable color/primary [Dark]" file-check "$here/file-check-bad.fig" "${sub[@]}"
expect "file-check empty file" "collection Color is missing" file-check "$here/empty.fig"
expect "geometry rejects audit options" "geometry takes no options" geometry "$here/clean.fig" --only FixtureBoard

# Override allowance: exact listed matches only.
ov() { echo --overrides "$here/$1"; }
out="$("$run" audit "$here/audit-bad.fig" --dumps "$here/dumps.json" $(ov overrides-title.json) 2>&1)"; status=$?
echo "== audit bad with a listed override (exit $status)"
grep -qF "fills/0/color is literal #ff0000" <<< "$out" || { echo "  MISSING: unrelated failure must remain"; bad=1; }
grep -qF "strokeWeight is literal 1" <<< "$out" || { echo "  MISSING: unrelated failure must remain"; bad=1; }
grep -qF "bound to color/surface, expected" <<< "$out" && { echo "  UNEXPECTED: listed deviation still fails"; bad=1; }
grep -qF '"overridesApplied": 1' <<< "$out" || { echo "  MISSING: overridesApplied 1"; bad=1; }
grep -qF "FixtureBoard/Title" <<< "$out" && grep -qF '"hits": 1' <<< "$out" || { echo "  MISSING: override list in info with hits"; bad=1; }

for f in overrides-wrong-path.json overrides-wrong-token.json; do
  out="$("$run" audit "$here/audit-bad.fig" --dumps "$here/dumps.json" $(ov $f) 2>&1)"; status=$?
  echo "== audit bad with $f (exit $status)"
  [[ $status -ne 0 ]] || { echo "  UNEXPECTED: wanted failures"; bad=1; }
  if [[ $f == overrides-wrong-path.json ]]; then
    grep -qF "fills/0/color bound to color/surface, expected color/primary" <<< "$out" || { echo "  MISSING: unlisted deviation must still fail"; bad=1; }
    grep -qF '"overridesApplied": 0' <<< "$out" || { echo "  MISSING: overridesApplied 0"; bad=1; }
  else
    grep -qF "fills/0/color bound to color/surface, expected color/error" <<< "$out" || { echo "  MISSING: wrong expectedToken must still fail"; bad=1; }
  fi
done

out="$("$run" audit "$here/clean.fig" --dumps "$here/dumps.json" $(ov overrides-wrong-path.json) 2>&1)"; status=$?
echo "== audit clean with an override that matches nothing (exit $status)"
[[ $status -ne 0 ]] && grep -qF "override unused" <<< "$out" || { echo "  UNEXPECTED: unused override must fail"; bad=1; }

bogus="$(mktemp)"; echo '{"version":1,"overrides":[{"board":"FixtureBoard","path":"FixtureBoard/Title","dumpToken":"color.primary"}]}' > "$bogus"
out="$("$run" audit "$here/clean.fig" --dumps "$here/dumps.json" --overrides "$bogus" 2>&1)"; status=$?
rm -f "$bogus"
echo "== audit clean with a malformed override (exit $status)"
[[ $status -ne 0 ]] && grep -qF "malformed entry" <<< "$out" || { echo "  UNEXPECTED: malformed override must fail"; bad=1; }
wrap="$(mktemp)"; echo '{"version":1,"overrides":[],"hitWrappers":[{"path":"FixtureBoard/Nope","reason":"fixture"}]}' > "$wrap"
out="$("$run" audit "$here/clean.fig" --dumps "$here/dumps.json" --overrides "$wrap" 2>&1)"; status=$?
rm -f "$wrap"
echo "== audit clean with a hit wrapper that matches nothing (exit $status)"
[[ $status -ne 0 ]] && grep -qF "hit wrapper unused" <<< "$out" || { echo "  UNEXPECTED: unused hit wrapper must fail"; bad=1; }
exit $bad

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
dumps=(--dumps "$here/dumps.json")
expect "file-check clean" clean file-check "$here/clean.fig" "${sub[@]}"
expect "audit clean" clean audit "$here/clean.fig" "${dumps[@]}"
expect "audit bad" "strokeWeight is literal 1|fills/0/color is literal #ff0000|fills/0/color bound to color/surface, expected color/primary" audit "$here/audit-bad.fig" "${dumps[@]}"
expect "audit bad 2" "no explicit Dark mode|paddingLeft is literal 12|shadow 0 differs from elevation/level1|placeholder node named 'Frame'|variants of FixtureSet: dump has 2, file has 1" audit "$here/audit-bad-2.fig" "${dumps[@]}"
expect "file-check bad" "missing variable color/textPrimary|variable color/primary [Dark]" file-check "$here/file-check-bad.fig" "${sub[@]}"
expect "file-check empty file" "collection Color is missing" file-check "$here/empty.fig"
exit $bad

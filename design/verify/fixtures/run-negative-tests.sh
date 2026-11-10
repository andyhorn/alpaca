#!/usr/bin/env bash
# Runs the scripts on every fixture and a file lacking everything; exits non-zero if any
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
boards=(--boards "$here/boards.json")
expect "file-check clean" clean file-check "$here/clean.fig" "${sub[@]}"
expect "audit clean" clean audit "$here/clean.fig" "${boards[@]}"
expect "audit literal fill" "strokeWeight is literal 1|paddingLeft is literal 12|fills/0/color is literal #ff0000" audit "$here/audit-literal.fig" "${boards[@]}"
expect "audit dark board without Dark mode" "FixtureBoard (Dark): board name ends in (Dark) but its root has no explicit Dark mode" audit "$here/audit-dark.fig" "${boards[@]}"
expect "audit off-table shadow" "matches no elevation/* entry" audit "$here/audit-shadow.fig" "${boards[@]}"
expect "audit non-drop-shadow effect" "FixtureBoard/Card: effect FOREGROUND_BLUR is not an allowed literal" audit "$here/audit-effect.fig" "${boards[@]}"
expect "audit duplicate board name" "FixtureBoard: 2 top-level nodes share this board name" audit "$here/audit-duplicate.fig" "${boards[@]}"
expect "audit missing board" "NoSuchBoard: expected board is missing from the file" audit "$here/clean.fig" --boards "$here/boards-missing.json"
expect "audit placeholder name" "placeholder node named 'Frame'" audit "$here/audit-placeholder.fig" "${boards[@]}"
expect "file-check bad" "missing variable color/textPrimary|variable color/primary [Dark]" file-check "$here/file-check-bad.fig" "${sub[@]}"
expect "file-check empty file" "collection Color is missing" file-check "$here/empty.fig"
expect "geometry rejects audit options" "geometry takes no options" geometry "$here/clean.fig" --boards "$here/boards.json"
exit $bad

#!/usr/bin/env bash
# Usage: design/verify/determinism.sh SCRATCH_DIR
# Builds twice from fresh into two scratch files, then runs `all` a second time on the first one, and
# diffs the geometry (verify/run-verify.sh geometry) after each step. Exit 0 only when both diffs are empty.
# Never touches design/out/alpaca.fig.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
build="$here/../build/run.sh"
verify="$here/run-verify.sh"

if [ "$#" -ne 1 ]; then
  echo "usage: $0 SCRATCH_DIR" >&2
  exit 2
fi
dir="$1"
mkdir -p "$dir"

# The hash is on the opening line with the boards object; diff the node lines only.
geometry() {
  "$verify" geometry "$1" | sed '/^{"hash"/d'
}

for n in a b; do
  "$build" "$dir/$n.fig" fresh > /dev/null
  "$build" "$dir/$n.fig" all > "$dir/$n.log"
  geometry "$dir/$n.fig" > "$dir/$n.geometry.json"
done

status=0
echo "== fresh vs fresh"
if diff "$dir/a.geometry.json" "$dir/b.geometry.json" > "$dir/fresh.diff"; then
  echo "identical ($(wc -l < "$dir/a.geometry.json" | tr -d ' ') lines)"
else
  echo "DIFFERENT: $(grep -c '^>' "$dir/fresh.diff") lines changed, see $dir/fresh.diff"
  status=1
fi

"$build" "$dir/a.fig" all > "$dir/a2.log"
geometry "$dir/a.fig" > "$dir/a2.geometry.json"
echo "== all, then all again"
if diff "$dir/a.geometry.json" "$dir/a2.geometry.json" > "$dir/rerun.diff"; then
  echo "identical"
else
  echo "DIFFERENT: $(grep -c '^>' "$dir/rerun.diff") lines changed, see $dir/rerun.diff"
  status=1
fi
exit "$status"

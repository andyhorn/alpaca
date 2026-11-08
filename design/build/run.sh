#!/usr/bin/env bash
# Usage: design/build/run.sh FILE PHASE
#   PHASE: fresh | all | smoke | <name of design/build/<name>.js>
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REF="$HERE/../ref"

if [ "$#" -ne 2 ]; then
  echo "usage: $0 FILE PHASE" >&2
  exit 2
fi
FILE="$1"
PHASE="$2"

# Pass JS in on stdin only; eval has no file access, so the data is injected.
bundle() {
  printf 'const TOKENS = '
  cat "$REF/tokens.json"
  printf ';\nconst ICONS = '
  cat "$REF/icons.json"
  printf ';\n'
  cat "$HERE/prelude.js"
  printf '\nawait loadFonts();\n'
  for script in "$@"; do
    cat "$script"
    printf '\n'
  done
}

run_scripts() {
  local out status
  set +e
  out="$(bundle "$@" | openpencil eval "$FILE" --stdin -w 2>&1)"
  status=$?
  set -e
  printf '%s\n' "$out"
  if [ "$status" -ne 0 ]; then
    echo "run.sh: script failed ($*)" >&2
    exit 1
  fi
}

case "$PHASE" in
  fresh)
    SEED="$(mktemp -d)"
    trap 'rm -rf "$SEED"' EXIT
    echo '<div></div>' > "$SEED/seed.html"
    openpencil import "$SEED/seed.html" -o "$FILE" > /dev/null
    CLEAN="$SEED/clean.js"
    echo 'ensureClean(); "clean"' > "$CLEAN"
    run_scripts "$CLEAN"
    ;;
  all)
    shopt -s nullglob
    for script in "$HERE"/[0-9][0-9]-*.js; do
      echo "== $(basename "$script")"
      run_scripts "$script"
    done
    ;;
  *)
    SCRIPT="$HERE/$PHASE.js"
    if [ ! -f "$SCRIPT" ]; then
      echo "run.sh: no such phase script: $SCRIPT" >&2
      exit 2
    fi
    run_scripts "$SCRIPT"
    ;;
esac

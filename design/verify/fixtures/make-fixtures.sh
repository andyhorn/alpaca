#!/usr/bin/env bash
# Regenerates clean.fig, audit-*.fig and file-check-bad.fig next to this script.
#
# Tokens subset present in every fixture (listed in subset.json):
#   color/primary, color/surface, color/textPrimary (both modes), spacing/sm, spacing/md,
#   radius/sm2, border/width, border/widthFocus (collection Border), and text/titleLarge/{size,lineHeight,letterSpacing}.
# Top-level boards (boards.json): FixtureBoard, FixtureBoard (Dark), FixtureSet, Chip.
#   clean.fig              bound everywhere audit.js checks; zero failures for both scripts.
#   audit-literal.fig      Card has a literal red fill; FixtureBoard's stroke weight is a literal 1 and paddingLeft a literal 12.
#   audit-dark.fig         FixtureBoard (Dark) has no explicit Dark mode.
#   audit-shadow.fig       Card shadow matches no elevation/* entry.
#   audit-placeholder.fig  a stray node is named 'Frame'.
#   audit-effect.fig       Card has a visible blur effect (the file format stores it as FOREGROUND_BLUR) (must fail without crashing).
#   audit-duplicate.fig    two top-level boards are named FixtureBoard.
#   file-check-bad.fig     color/primary Dark value is wrong and color/textPrimary is missing.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

echo '<div></div>' > "$work/seed.html"
openpencil import "$work/seed.html" -o "$work/seed.fig" > /dev/null

build() {
  local variant="$1" out="$2"
  cp "$work/seed.fig" "$work/$variant.fig"
  node - "$here" "$variant" > "$work/$variant.js" <<'JS'
const fs = require('fs');
const [, , here, variant] = process.argv;
const tokens = fs.readFileSync(`${here}/../../ref/tokens.json`, 'utf8');
const body = fs.readFileSync(`${here}/gen.js`, 'utf8');
process.stdout.write(`const TOKENS = ${tokens};\nconst VARIANT = ${JSON.stringify(variant)};\n${body}`);
JS
  openpencil eval "$work/$variant.fig" --stdin -o "$out" < "$work/$variant.js" > /dev/null
  echo "wrote $out"
}

build clean "$here/clean.fig"
build audit-literal "$here/audit-literal.fig"
build audit-dark "$here/audit-dark.fig"
build audit-shadow "$here/audit-shadow.fig"
build audit-placeholder "$here/audit-placeholder.fig"
build audit-effect "$here/audit-effect.fig"
build audit-duplicate "$here/audit-duplicate.fig"
build check-bad "$here/file-check-bad.fig"

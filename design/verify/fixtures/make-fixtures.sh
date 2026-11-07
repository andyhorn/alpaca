#!/usr/bin/env bash
# Regenerates clean.fig, audit-bad.fig, audit-bad-2.fig and file-check-bad.fig next to this script.
#
# Tokens subset present in every fixture (listed in subset.json):
#   color/primary, color/surface, color/textPrimary (both modes), spacing/sm, spacing/md,
#   radius/sm2, border/width, border/widthFocus (collection Border), and text/titleLarge/{size,lineHeight,letterSpacing}.
# Boards (matched against dumps.json, not design/ref): FixtureBoard, FixtureSet, Chip.
#   clean.fig          bound everywhere audit.js checks; zero failures for both scripts.
#   audit-bad.fig      Card has a literal red fill; Title's fill is bound to color/surface,
#                      the dump expects color/primary;
#                      FixtureBoard's stroke weight is a literal 1.
#   audit-bad-2.fig    Dark panel lacks its explicit Dark mode, board paddingLeft is a literal 12,
#                      Card shadow differs from elevation/level1, a stray 'Frame' node exists,
#                      FixtureSet has one variant instead of two.
#   file-check-bad.fig color/primary Dark value is wrong and color/textPrimary is missing.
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
build audit-bad "$here/audit-bad.fig"
build audit-bad-2 "$here/audit-bad-2.fig"
build check-bad "$here/file-check-bad.fig"

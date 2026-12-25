#!/usr/bin/env bash
# Regenerate every iOS AppIcon PNG from the vector source
# (apps/alpaca_app/assets/icon/app_icon.svg).
#
# Requires ImageMagick 7 (`magick`). The SVG deliberately uses no
# transforms or gradients: ImageMagick's built-in SVG renderer mishandles
# rotate() centres and renders banded gradients. Edit the SVG, then
# rerun this script; Contents.json does not change.
set -euo pipefail

cd "$(dirname "$0")/.."

SRC="apps/alpaca_app/assets/icon/app_icon.svg"
OUT="apps/alpaca_app/ios/Runner/Assets.xcassets/AppIcon.appiconset"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

magick -density 72 "$SRC" -resize 1024x1024 -depth 8 -alpha remove "$TMP/master.png"

# filename: pixel size (point size x scale, per Contents.json)
while IFS=: read -r file px; do
  [ -z "$file" ] && continue
  if [ "$px" = 1024 ]; then
    cp "$TMP/master.png" "$OUT/$file"
  else
    magick "$TMP/master.png" -resize "${px}x${px}" -depth 8 "$OUT/$file"
  fi
done <<'EOF'
Icon-App-20x20@2x.png:40
Icon-App-20x20@3x.png:60
Icon-App-29x29@1x.png:29
Icon-App-29x29@2x.png:58
Icon-App-29x29@3x.png:87
Icon-App-40x40@2x.png:80
Icon-App-40x40@3x.png:120
Icon-App-60x60@2x.png:120
Icon-App-60x60@3x.png:180
Icon-App-20x20@1x.png:20
Icon-App-20x20@2x.png:40
Icon-App-29x29@1x.png:29
Icon-App-29x29@2x.png:58
Icon-App-40x40@1x.png:40
Icon-App-40x40@2x.png:80
Icon-App-76x76@1x.png:76
Icon-App-76x76@2x.png:152
Icon-App-83.5x83.5@2x.png:167
Icon-App-1024x1024@1x.png:1024
EOF

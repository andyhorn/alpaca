#!/usr/bin/env bash
# Usage: export-screens.sh OUT_DIR
# Exports the "Screens (Light)" and "Screens (Dark)" pages of design/out/alpaca.fig at 2x
# and crops each board into OUT_DIR/<scene>-<light|dark>.png, the names the screenshot
# harness (apps/alpaca_app/test/screenshots) writes. Boards are cropped by frame position,
# because --node ids repeat across pages.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
fig="$here/../out/alpaca.fig"
scale=2

if [ "$#" -ne 1 ]; then
  echo "usage: export-screens.sh OUT_DIR" >&2
  exit 2
fi
[ -f "$fig" ] || { echo "file not found: $fig" >&2; exit 2; }
out="$1"
mkdir -p "$out"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

export_page() {
  local page="$1" mode="$2"
  local page_png="$work/$mode.png"
  openpencil export "$fig" --page "$page" -s "$scale" -o "$page_png" >/dev/null
  openpencil tree "$fig" --page "$page" --depth 2 --json |
    node -e '
      const sections = JSON.parse(require("fs").readFileSync(0, "utf8"));
      const scenes = new Set([
        "home", "chat", "chat-empty", "chat-no-models", "sessions", "sessions-empty", "sessions-error",
        "dialog-delete-chat", "models", "models-empty", "models-pulling", "dialog-load-model",
        "servers", "servers-empty", "servers-discovered", "dialog-add-server", "dialog-system-prompt", "settings", "settings-web",
      ]);
      const slug = (name) => {
        const scene = name
          .replace(/ \(Dark\)$/, "")
          .toLowerCase()
          .replace(/[^a-z0-9]+/g, "-")
          .replace(/^-|-$/g, "")
          .replace(/^chat-sessions/, "sessions");
        if (!scenes.has(scene)) {
          console.error(`no harness scene for board "${name}"`);
          process.exit(1);
        }
        return scene;
      };
      const seen = new Set();
      const originX = Math.min(...sections.map((s) => s.x));
      const originY = Math.min(...sections.map((s) => s.y));
      for (const s of sections) {
        for (const f of s.children || []) {
          if (f.type !== "FRAME") continue;
          const scene = slug(f.name);
          if (seen.has(scene)) {
            console.error(`two boards map to the scene "${scene}"`);
            process.exit(1);
          }
          seen.add(scene);
          const box = [s.x + f.x - originX, s.y + f.y - originY, f.width, f.height].map(Math.round);
          console.log([scene, ...box].join(" "));
        }
      }
    ' |
    while read -r scene x y w h; do
      sips -c "$((h * scale))" "$((w * scale))" \
        --cropOffset "$((y * scale))" "$((x * scale))" \
        "$page_png" --out "$out/$scene-$mode.png" >/dev/null
      echo "$scene-$mode.png" >>"$work/written"
    done
}

touch "$work/written"
export_page "Screens (Light)" light
export_page "Screens (Dark)" dark

count="$(wc -l <"$work/written" | tr -d ' ')"
if [ "$count" -ne 38 ]; then
  echo "expected 38 crops, wrote $count" >&2
  exit 1
fi
echo "wrote $count crops to $out"

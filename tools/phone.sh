#!/usr/bin/env bash
# Use only the original-asset project, never the bundled legacy demo.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
dest="${1:?Pass a fresh absolute output directory}"
bin="${GODOT_BIN:-godot}"
work="$dest/project"
out="$dest/game"
python3 "$root/tools/prepare_smoke_project.py" "$work"
mkdir -p "$out"
mv "$work/tests" "$dest/checks"
cp "$root/tools/phone_presets.cfg" "$work/export_presets.cfg"
cp "$root/tools/phone_icon.svg" "$work/icon.svg"
# ETC2 textures are required by mobile WebGL and the iOS exporter.
printf '\ntextures/vram_compression/import_etc2_astc=true\n' >> "$work/project.godot"
sed -i.bak -e 's|config/name="ducees"|config/name="Duckees"|' \
  -e 's|stretch/mode="canvas_items"|stretch/mode="viewport"|' "$work/project.godot"
rm "$work/project.godot.bak"
printf '\n[input_devices]\npointing/emulate_touch_from_mouse=true\n' >> "$work/project.godot"
preset=Phone
file=index.html
if [[ "${2:-}" == ios ]]; then
  [[ "${APPLE_TEAM_ID:-}" =~ ^[A-Z0-9]{10}$ ]] || { echo 'Set APPLE_TEAM_ID to your ten-character team ID.'; exit 1; }
  sed -i.bak "s/app_store_team_id=\"\"/app_store_team_id=\"$APPLE_TEAM_ID\"/" "$work/export_presets.cfg"
  rm "$work/export_presets.cfg.bak"
  preset=iPhone
  file=Duckees.ipa
fi
printf '\n[duckees]\nbuild_id="%s"\n' "${GITHUB_SHA:-local}" >> "$work/project.godot"
"$bin" --headless --path "$work" --import
"$bin" --headless --path "$work" --export-release "$preset" "$out/$file"
"$bin" --headless --path "$work" --script "$root/tools/export_notices.gd" -- "$out/NOTICES.txt"
if [[ "$preset" == Phone ]]; then
  for ext in html js pck wasm; do test -s "$out/index.$ext"; done
else
  test -d "$out/Duckees.xcodeproj"
fi

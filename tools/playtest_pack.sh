#!/usr/bin/env bash
# Build the pack without ever opening the legacy asset project in an editor.
set -euo pipefail
: "${GODOT_BIN:?Set GODOT_BIN to the Godot executable}"
: "${RUNNER_TEMP:?Set RUNNER_TEMP to a fresh scratch directory}"
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$RUNNER_TEMP/playtest-project"
out="$RUNNER_TEMP/playtest"
build="${GITHUB_SHA:-dev}"
[[ "$build" =~ ^[[:alnum:]]+$ ]]
python3 "$root/tools/prepare_smoke_project.py" "$work"
mkdir -p "$out"
bash "$root/tools/fetch_webrtc.sh" "$RUNNER_TEMP/rtc"
# The export runs on Linux. Load the Windows runtime from the executable
# directory only when opening Private party on the target platform.
plugin="$RUNNER_TEMP/rtc/addons/webrtc_native"
cp "$plugin"/lib/*.dll "$out/"
sed 's|"lib/|"|g' "$plugin/webrtc_native.gdextension" > "$out/webrtc_native.gdextension"
# Keep test harnesses out of the distributed data. Tag every lobby with its build.
mv "$work/tests" "$RUNNER_TEMP/playtest-checks"
cp "$root/tools/playtest_export.cfg" "$work/export_presets.cfg"
printf '\n[duckees]\n\nbuild_id="%s"\n' "${build:0:8}" >> "$work/project.godot"
timeout 90s "$GODOT_BIN" --headless --path "$work" --import 2>&1 | tee "$RUNNER_TEMP/pack-import.log"
timeout 90s "$GODOT_BIN" --headless --path "$work" --export-pack "Windows Desktop" "$out/Duckees.pck" 2>&1 | tee "$RUNNER_TEMP/export.log"
test -s "$out/Duckees.pck"
timeout 30s "$GODOT_BIN" --headless --path "$work" --script "$root/tools/export_notices.gd" -- "$out/NOTICES.txt"
test -s "$out/NOTICES.txt"
{
  echo
  echo 'WebRTC native 1.2.1-stable, unmodified. Source and component revisions:'
  echo 'https://github.com/godotengine/webrtc-native/tree/1.2.1-stable/thirdparty'
  for license in "$plugin"/LICENSE.*; do echo; echo "$(basename "$license")"; cat "$license"; done
} >> "$out/NOTICES.txt"
cp "$root/docs/playtest.txt" "$out/START-HERE.txt"
printf '\nBuild %s\n' "$build" >> "$out/START-HERE.txt"
# Load the exported resources without access to the staging project.
cd "$out"
timeout 30s "$GODOT_BIN" --headless --main-pack "$out/Duckees.pck" --quit-after 10 2>&1 | tee "$RUNNER_TEMP/pack-check.log"
if grep -E 'ERROR:|Parse Error|Failed to load' "$RUNNER_TEMP"/{pack-import,export,pack-check}.log; then exit 1; fi
timeout 60s "$GODOT_BIN" --headless --main-pack "$out/Duckees.pck" --fixed-fps 60 --script "$root/tests/test_party_cart.gd" 2>&1 | tee "$RUNNER_TEMP/pack-route.log"
if grep -E 'ERROR:|FAIL:' "$RUNNER_TEMP/pack-route.log"; then exit 1; fi
grep -F 'Duckees physical route:' "$RUNNER_TEMP/pack-route.log"

# Official release templates can ignore --script. Build a CI-only twin with
# the external SceneTree test driver as main loop. Never ship this pack.
cd "$root"
mkdir "$RUNNER_TEMP/party-test"
{ echo 'class_name DuckeesPeerCheck'; cat tests/smoke_network.gd; } > "$work/peer_check.gd"
sed -i '/^\[application\]/a run/main_loop_type="DuckeesPeerCheck"' "$work/project.godot"
timeout 60s "$GODOT_BIN" --headless --path "$work" --import
timeout 60s "$GODOT_BIN" --headless --path "$work" --export-pack "Windows Desktop" "$RUNNER_TEMP/party-test/Duckees.pck"

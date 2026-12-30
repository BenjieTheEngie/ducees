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
cp -R "$RUNNER_TEMP/rtc/addons" "$work/"
plugin="$work/addons/webrtc_native"
cp "$plugin"/lib/*.dll "$out/"
# The Linux editor uses the debug library when loading this Windows pack.
mkdir -p "$out/addons/webrtc_native/lib"
cp "$plugin"/lib/*.so "$out/addons/webrtc_native/lib/"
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
  echo 'WebRTC native 1.2.2-stable, unmodified. Source and component revisions:'
  echo 'https://github.com/godotengine/webrtc-native/tree/1.2.2-stable/thirdparty'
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

export DUCKEES_SIGNAL_DIR="$RUNNER_TEMP/rtc-messages"
mkdir "$DUCKEES_SIGNAL_DIR"
pids=()
for role in host client; do
  timeout 75s "$GODOT_BIN" --headless --main-pack "$out/Duckees.pck" --script "$root/tests/smoke_network.gd" -- "--$role" --rtc > "$RUNNER_TEMP/rtc-$role.log" 2>&1 &
  pids+=("$!")
done
result=0
for pid in "${pids[@]}"; do wait "$pid" || result=1; done
cat "$RUNNER_TEMP"/rtc-*.log
test "$result" -eq 0
if grep -E 'ERROR:|FAIL:|Unable to send packet' "$RUNNER_TEMP"/rtc-*.log; then exit 1; fi
for role in host client; do grep -F "Duckees network $role:" "$RUNNER_TEMP/rtc-$role.log"; done
rm "$out"/addons/webrtc_native/lib/*.so
rmdir "$out/addons/webrtc_native/lib" "$out/addons/webrtc_native" "$out/addons"

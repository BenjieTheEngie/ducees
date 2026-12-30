#!/usr/bin/env bash
# Use the same unmodified Godot extension for integration tests and Windows.
set -euo pipefail
out="${1:?Pass an empty destination for the native runtime}"
mkdir -p "$out"
cd "$out"
curl -fsSL --retry 2 https://github.com/godotengine/webrtc-native/releases/download/1.2.2-stable/godot-extension-webrtc_native.zip -o rtc.zip
echo '98e9446921740d995bd9ca1be48798dc3c2ceed51e044a25ce18b3cff11f56e5  rtc.zip' | sha256sum -c -
unzip -q rtc.zip '*gdextension' '*linux.template_debug.x86_64.so' '*windows.template_release.x86_64.dll'
unzip -Z1 rtc.zip | grep -Ei 'license|copyright|notice|\.txt$' || true
rm rtc.zip
find . -type f

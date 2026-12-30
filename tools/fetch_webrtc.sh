#!/usr/bin/env bash
# Use the same unmodified Godot extension for integration tests and Windows.
set -euo pipefail
out="${1:?Pass an empty destination for the native runtime}"
mkdir -p "$out"
cd "$out"
curl -fsSL --retry 2 https://github.com/godotengine/webrtc-native/releases/download/1.2.1-stable/godot-extension-webrtc_native.zip -o rtc.zip
echo 'f37d03da03da3ff0d092542a04586644f889135cb7a1c3566ad57513203a553b  rtc.zip' | sha256sum -c -
unzip -q rtc.zip '*gdextension' '*/LICENSE.*' '*linux.template_debug.x86_64.so' '*windows.template_release.x86_64.dll'
test -f addons/webrtc_native/LICENSE.webrtc-native
rm rtc.zip
find . -type f

# Duckees on iPhone

Open the private game link in Safari. Sign in with the account that owns the game if asked. Tap Share, Add to Home Screen, turn on Open as Web App, then tap Add. Launch from the icon and turn the phone sideways with portrait lock off.

The web edition needs a connection at launch. The PC can stay off. Progress is stored in the browser or installed web app on this device. Install before starting a long run to keep progress in one place. Clearing site data can erase it. Browser play supports solo matches, Practice and Van Rally. LAN uses native networking and is hidden here.

## First playtest

1. Try Market in Practice. Drag the left stick forward, then past the top of the ring to sprint. Reverse by pulling down. Swipe with your other thumb on the store view to look around. Tap Quack to stun an employee.
2. Tap the map to collapse it and the camera icon to change views. Pause while moving. Release your thumb and resume. The cart should coast to rest.
3. Return to the menu and start Van Rally. Drive past the curb and tap Peel. Follow the gold route. Check the map and buttons for clipping near the camera cutout.
4. Finish a timed run, check the locker balance, close the app and reopen it from the same icon. Confirm the balance persisted. Record the phone model, iOS version, store and mode if reporting a problem.

## Rebuild

Run the Duckees phone workflow manually or push to master with `[phone]` in the commit message. Download Duckees-Phone from the successful run. Serve the extracted contents together at an HTTPS origin that supports WebAssembly. Keep NOTICES.txt with the game. The workflow builds the artifact only. Updating the private site is a separate deployment.

For local development use Godot 4.7.2 with matching web templates, Python 3 and Bash. From the repository root run the following commands once per fresh output directory.

```bash
dest="$(mktemp -d)"
bash tools/phone.sh "$dest"
python3 tools/pocket.py "$dest/game"
```

The second command after creating the directory replaces the raw export shell and compresses the engine for hosting. Check the loader patch when changing Godot versions. The browser needs WebGL 2, WebAssembly and gzip DecompressionStream.

## Native iPhone track

On macOS with Xcode and matching Godot iOS templates, set APPLE_TEAM_ID in your shell, check the bundle ID in tools/phone_presets.cfg and run `bash tools/phone.sh "$(mktemp -d)" ios`. This preset requests an Xcode project only. It still needs signing and device testing. Never commit signing keys or provisioning profiles.

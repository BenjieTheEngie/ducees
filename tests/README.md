# Duckees validation

The active store and original assets are the focus. Legacy purchased asset packs and the old nested project remain in Git, but are intentionally excluded from the isolated engine test. None of the validation scripts modify the working project or your normal records.

## Static checks (Python 3, no Godot required)

From the root repository:
```sh
python3 tools/validate_project.py
```

Checks active resource references, scene parent/resource IDs, product counts, unique shopping triggers, menu wiring, and approximate planar player clearance / reachability. It does not simulate cart dynamics.

## Headless engine smoke (Godot 4.7.2)

Use an empty folder outside the repository. Example on Linux/macOS:
```sh
testdir="$(mktemp -d)"
python3 tools/prepare_smoke_project.py "$testdir"
godot --headless --path "$testdir" --import
godot --headless --path "$testdir" --script res://tests/smoke_store.gd
```

Windows: use the Godot console executable, Python, and a new empty folder in your temporary directory. The test exercises timer formatting, personal records, menu selection, actual Area3D pickup and checkout signals, duplicate rejection, pause accounting, results and replay, and all three modes.

These tests are not a visual playtest. Confirm movement, cart steering, collision feel, marker visibility, audio levels and layout on your machine before release. The shopping smoke test above is single-player; the workflow also runs delivery, authority, layout, power-up, cart motion, snapshot codec, and two-/four-peer ENet tests.

The codec test checks the largest supported snapshot (661 payload bytes), exact round-trip of game state, collected item ordering, and malformed-packet rejection. The four-peer test also covers a connected rematch, previous-match/duplicate/malformed snapshots, previous-match input, and a client leaving while the remaining party completes a match. The network CI steps fail on oversized-unreliable-packet and ENet send warnings as well as script/assertion failures. Run actual LAN tests to judge perceived latency and control responsiveness.

## Desktop Van Rally

Use the same isolated project with a desktop or virtual X display.

```sh
godot --path "$testdir" --fixed-fps 60 --disable-render-loop --script res://tests/test_van_rally.gd
```

The driver uses steering and throttle actions plus F key events. All seven stops must complete with eight turns and seven successful rival slowdowns. The headless match suite separately checks wrong addresses, rally restart and wallet isolation.

## Desktop solo route

Run these on the isolated project after import. Each run uses a fixed three-item order, the normal cart physics, live traffic and physical Shift + W events. The shopper passes a carton, checks out, sprints to the van and delivers one order. The test checks payment, respawn and camera restoration. The locker test in CI also loads a pre-repricing profile with an already purchased crown.

```sh
godot --path "$testdir" --fixed-fps 60 --disable-render-loop --script res://tests/test_solo_cart.gd
godot --path "$testdir" --fixed-fps 60 --disable-render-loop --script res://tests/test_solo_cart.gd -- --chase
```

Use a desktop or virtual X display. Headless Godot cannot capture the mouse for the solo controller. Leave the test window focused and avoid moving the mouse until the process exits. The test suppresses rendering to run faster. A successful run prints 23/23 for each camera.

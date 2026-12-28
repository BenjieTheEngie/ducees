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

These tests are not a visual playtest. Confirm movement, cart steering, collision feel, marker visibility, audio levels and layout on your machine before release. The runtime test is intentionally limited to single-player.

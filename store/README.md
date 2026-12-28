# Duckees store v2 reconstruction

The active menu now launches `res://store/StoreGame.tscn`. The original `res://prototype/shopping_prototype.tscn` is still available for regression tests. This restores the approved earlier store schematic on master; it is not the inaccessible Quackers branch.

- 36 shelves, 8 signed aisles, produce below deli, entrance statue, deli, fridge/freezer, bakery, two checkout lanes.
- 356 decorative product instances, 24 unique product pickups, 5 random shopping objectives per round.
- Aisle and department hints appear in the list. Gold labels mark requested products, and stock remains visible when you collect an item.
- Trigger areas sit in navigable spaces beside fixtures instead of inside shelf collisions.
- A single Level instance provides the player/cart and floor. Floor visuals now line up with the collision plane.
- The timer, successful checkout, and results screen use the existing single-player manager.

## Run

Open the root project.godot (not the old nested ducees-Quackers copy). Press F5, then Start Shopping. F6 can run StoreGame directly. For the old prototype, open prototype/shopping_prototype.tscn and press F6.

## Manual test checklist

1. Spawn inside the entrance at (6, 1.011, 10). Move through all A/B aisles and departments.
2. Confirm five distinct items and location hints appear. Unrequested products remain visible.
3. Touch one gold product marker in an aisle; the item checks off exactly once.
4. Attempt early checkout; the list stays active and the round does not finish.
5. Collect every requested item, enter either green checkout zone, and verify the results.
6. Return to the main menu, start again, and check that the list and timer reset.
7. Verify the legacy shopping prototype still collects and checks out.

The current version is single-player. The scene has not yet been tested in the Godot runtime. Tune marker positions/cart collision after the first playtest.

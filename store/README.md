# Duckees store v2 restoration

Restores the agreed November floor plan as editable Godot scenes: four A rows, four B rows, 36 shelf units, produce below the deli, the entrance statue, bakery/fridges, and two checkout counters. The shelf prefab uses a simplified full-volume collision on environment layer 3 (bit value 4) for reliable aisle navigation. Store geometry stays independent of the round manager and UI.

Coordinates: store root at Y=0; A/B row X centers -10.7, -6.6, -2.5, 1.6; entrance X=2..10, Z=13.4; produce (-16, 5.3) X/Z; statue (13, 8) X/Z. This is a reconstruction of the approved earlier schematic, not a copy of the inaccessible Quackers branch. No existing scenes are removed.

Run the store gameplay scene once it is integrated. Until then this scene alone has no camera/player.

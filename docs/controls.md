# Cart controls and pause

- W/S or up/down: forward and reverse; reverse is slower.
- A/D or left/right: steer. Mouse also steers yaw and controls camera pitch.
- Escape: pause/resume in the store. The old prototype retains its cursor-toggle behavior.
- Resume, restart the current round, or return to the menu from pause.

Player acceleration and braking are delta-based. The physics-owned cart uses bounded linear/angular chase velocities and a separate top-level transform, plus a visible original low-poly basket and wheels. Environment colliders stay on bit 4. This is still a local prototype, not final cart physics or network prediction. Tune offsets, gains and acceleration after playtesting. The pause overlay explicitly excludes paused time from the round clock.

Regression checks: spawn, reverse, turn in an aisle, collide with walls, avoid cart spikes when rotating, pause for several seconds, resume, verify time did not advance, restart, and return to the menu.

## Race display

Press M to hide or restore the map. V switches camera while shopping. Yellow marks show remaining groceries, then both checkouts, the loading pad and the delivery address. The ring and highlighted item show the closest target by straight-line distance. The bottom arrow turns relative to your heading. It does not plot a route around shelves. White marks your direction on the fixed map. Coral dots show other racers within its bounds. A held power appears with its F prompt in parties. Esc frees the mouse in multiplayer while the clock continues.

# Cart and delivery movement

Solo and host-simulated multiplayer now use the same horizontal motion model. Acceleration and braking work along the facing direction, and lateral velocity decays with grip instead of snapping instantly to the new heading. Delivery vans have lower lateral grip, a higher speed cap, and slower steering. The model is intentionally arcade-oriented rather than a realistic vehicle simulation.

A multiplayer van collides with the environment, but does not block other shoppers or vans during loading and delivery; this prevents shared loading-bay deadlocks in the current prototype. Shopping characters retain their normal collision mask. Multiplayer carts remain attached visual models rather than synchronized independent rigid bodies.

Headless tests cover acceleration, braking and reverse, lateral momentum, speed limits, grip, stopping, and timestep consistency. Manual steering/comfort and balance tests are still required.

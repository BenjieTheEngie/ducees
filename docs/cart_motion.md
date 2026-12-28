# Cart and delivery movement

Solo and host-simulated multiplayer now use the same horizontal motion model. Acceleration and braking work along the facing direction, and lateral velocity decays with grip instead of snapping instantly to the new heading. Delivery vans have lower lateral grip, a higher speed cap, and slower steering. The model is intentionally arcade-oriented rather than a realistic vehicle simulation.

A multiplayer van collides with the environment, but does not block other shoppers or vans during loading and delivery; this prevents shared loading-bay deadlocks in the current prototype. Shopping characters retain their normal collision mask. Multiplayer carts have a 0.72 × 0.62 × 1.02 m basket collider fixed to the host-driven shopper, centered 1.19 m ahead. Turning checks the basket every 0.04 radians or less. A blocked turn drops excess input so the next opposite input takes effect immediately. Back up to free the cart at a wall. A basket or shopper can collect a grocery. Checkout, loading and payment still require the shopper or vehicle. The single replicated transform controls the whole rig, so there are no new fields on the movement wire.

The test in tests/test_party_cart.gd drives a fixed A4 and B4 order to checkout and through the entrance to the van and drop-off with normal throttle, braking, a detour around the B4 carton and a sprint to the loading bay. Its seed is fixed and NPC collisions are disabled for repeatability. Carton collisions, reversing, blocked turns and client smoothing use separate controlled fixtures.

Headless tests cover acceleration, braking and reverse, lateral momentum, speed limits, grip, stopping, and timestep consistency. Manual steering/comfort and balance tests are still required.

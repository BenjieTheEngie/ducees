# Arcade delivery route

Checkout moves an order into the loading stage. Push the cart through the entrance to the marked outdoor loading bay; the player switches into a low-poly delivery van, facing the road. W/S drive forward/reverse, A/D steer. Follow the short road through the curb opening and reach the highlighted drop-off. Only that stage earns the delivery payment. The prototype compresses the return journey by placing the racer at the entrance with a fresh order. Practice still ends at checkout.

The same state machine is used in solo and peer-hosted matches. Host validates loading and drop-off positions and simulates van input. Cars have a wider collision shape, faster movement, third-person camera, and original primitive art. This is arcade kinematic movement, not final vehicle simulation, traffic, or a separate delivery map. No payout if the match expires during loading/driving. The tests check both stages, no premature rewards, cart restoration, and actual remote van input.

Provisional decisions: short road in the same map, automatic vehicle loading and automatic return after delivery. These can be expanded into longer driving routes later.

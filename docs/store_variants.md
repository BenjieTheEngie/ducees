# Seeded supermarket variation

Timed solo matches and private parties swap pairs of same-facing aisle stock groups (A1/A3, A2/A4, B1/B3, B2/B4). Product visuals and collection locations move together; shopping list hints reflect actual placement. Four carton obstacles are seeded from ten bypassable corridor positions, away from pickup triggers. Geometry and checkout/delivery locations remain fixed, so this is pseudo-random stocking and obstruction rather than arbitrary maze generation. Practice is fixed-layout.

The host transmits the seed at match start; both peers reproduce the same stock and obstacle configuration. Host-authoritative wandering human shoppers use the existing three route loops and replicate position/yaw to clients. Clients do not run independent NPC physics. The previous duck shopper scene remains available, but people now fit the worker-uniform visual direction while the duck stays the mascot.

Tests exercise deterministic reapplication, product IDs, shelf/trigger alignment and clearance over 30 seeds, plus shared layout signature and shopper snapshots in the live peer test. This is a first-pass layout variant, not full procedural store geometry or navigation-mesh AI.

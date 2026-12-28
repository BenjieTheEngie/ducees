# Multiplayer architecture and first party prototype

Main menu -> Multiplayer - Private Party. Host creates an ENet server (default UDP 24567); friends join using the host's LAN/direct IP and same port. Host starts with 2-4 connected players. Direct IP is not matchmaking or NAT traversal. Host firewall must permit the selected UDP port; use LAN first. No public service or cloud deployment is needed.

## Authority
Only the peer host simulates the racer CharacterBody3D from bounded throttle/yaw/pitch commands, tracks shared five-minute countdown, validates proximity to grocery pickups, checkout, loading bay, and delivery drop-off, and awards cash. Identical seeded order sequences provide a provisional fairness rule; each player's collected groceries and earnings remain independent. Host sends visual snapshots around 20 Hz and final standings reliably. Equal earnings share a place. A stale input stops driving; duplicate commands are rejected. Disconnected clients are removed; host disconnect ends the match.

## Prototype limits
Remote carts are visuals attached to host-driven character bodies, not synchronized rigid bodies. Host-simulated wandering NPCs, seeded aisle variations, energy boosts, temporary spills and cartoon knockdowns are synchronized. No client prediction/interpolation, security against malicious hosts, relay/NAT traversal, or Steam integration yet. The local solo and practice modes retain their separate existing cart physics and local wallet. Escape releases the mouse but does not pause a shared match. Human grocery-uniform models are original low-poly placeholders consistent with the notes.

The GitHub validation workflow includes two- and four-process localhost integration tests covering real input packets, host-side collection, delivery, earnings, final standings and rematches. A manual LAN playtest with friends is still needed.

Completed party results now credit the local wallet once per randomly identified match; solo and party best scores are separate. The host can return all connected players to the lobby for another match without reconnecting. This is local progress only and intentionally not an anti-cheat online economy.

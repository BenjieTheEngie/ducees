# Multiplayer architecture

Target: peer-hosted four-player direct-IP games, one host-authoritative match clock and money score. Individual racers retain separate collection, checkout, delivery and order state. Initial order sequences use the same seed for fairness; the host awards payment only after a completed checkout and arrival at the outdoor loading bay. Equal earnings share the same finishing place.

The match authority is deliberately scene-independent and tested directly. Network clients must not send inventory, rewards, or arbitrary world positions; the eventual host simulates movement from bounded input and evaluates proximity to product/checkouts/delivery. The host can still cheat in a peer-hosted game; no promise of competitive anti-cheat or dedicated servers.

Current scope: local direct-IP/LAN, not internet matchmaking, relay, NAT traversal, Steam integration or networked cart rigid-body physics. These are separate milestones. Offline modes stay available.

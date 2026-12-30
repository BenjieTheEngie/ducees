# Multiplayer architecture and first party prototype

## Internet playtest for two Windows PCs

Use the same Windows archive from a successful validation run. Keep the DLL and extension descriptor next to Duckees.exe. In the editor the P2P control appears only when the official webrtc-native extension is installed. The packaged Windows build loads the pinned runtime when Private party opens. The web edition remains solo.

1. Host picks the store. Both players open **Private party → Online P2P** and compare the build code.
2. Host selects **Create invite**, then **Copy invite** once discovery finishes. Send the complete message privately.
3. Guest copies that message to the clipboard, clicks **Paste invite**, waits for **Copy reply** and sends the copied reply back immediately.
4. Host copies the reply and selects **Paste reply**. When both shoppers appear, start Quick shop. Complete an order and use Next match to try another round with the same connection.

Codes contain WebRTC session information and network addresses. Treat them as private and accept them only from your co-player. The checksum detects copy errors. It does not authenticate the sender. Each reply is tied to one host session. Cancel or exit to retire it. Host invites expire in the lobby after five minutes. Once a guest pastes an invite, exchange the reply promptly because the underlying connection attempt can expire sooner.

Only the two players handle signaling through their private messages. WebRTC gathers local candidates and uses Cloudflare STUN on UDP 3478 to discover public addresses. The host is peer 1 and the guest is peer 2. Gameplay uses the existing SceneMultiplayer RPCs over WebRTC data channels. No TURN relay, persistent server or account is provisioned. Some NAT combinations and restrictive firewalls prevent direct play. Retry with a fresh invite and switch hosts. Keep security settings intact. If both PCs already share a trusted private network, use LAN instead.

The Windows check launches two real release processes on one runner. A separate test pack adds the automated driver to the same project. The distributed pack omits the driver and gets its own startup check. It substitutes local test files for the two messages and disables external STUN. A passing test covers the direct connection, gameplay, score, rematch and guest departure. It cannot verify two residential routers, public discovery or real internet latency.

## LAN

Main menu -> Private party. Host creates an ENet server (default UDP 24567); friends join using the host's LAN/direct IP and same port. Host starts with 2-4 connected players. Direct IP is not matchmaking or NAT traversal. Host firewall must permit the selected UDP port; use LAN first. No public service or cloud deployment is needed.

## Authority
Only the peer host simulates the racer CharacterBody3D from bounded throttle/yaw/pitch commands, tracks shared five-minute countdown, validates proximity to grocery pickups, checkout, loading bay, and delivery drop-off, and awards cash. Identical seeded order sequences provide a provisional fairness rule; each player's collected groceries and earnings remain independent. Host sends versioned, self-contained binary snapshots around 20 Hz and final standings reliably. The largest supported snapshot is 661 payload bytes (four full eight-item orders, 20 cases, nine NPCs and twelve spills). Static station definitions are reconstructed from the shared game version. An explicit match ID and sequence reject stale or duplicate updates, and input carries its match ID, vehicle mode and a sprint request. The host owns sprint charge and cooldown. Each pose includes two bytes of sprint state. Snapshot version 3 requires every peer to use the same build. The host is the only recipient of player input; automatic peer relay is disabled. Equal earnings share a place. A stale input stops driving; duplicate commands are rejected. Disconnected clients are removed; host disconnect ends the match.

## Prototype limits
Each host-driven shopping body includes both a shopper capsule and a fixed basket collider. A basket sweep limits steering into obstacles. Host-simulated wandering NPCs, seeded aisle variations, energy boosts, temporary spills and cartoon knockdowns are synchronized. Remote racer and NPC visuals smooth toward host poses; large jumps and cart/van changes snap immediately. Clients blend their own small position and heading changes over 50 ms. Camera pitch is immediate. Teleports and van changes snap directly to the confirmed position. There is no client movement prediction. The host must be trusted. There is no Steam integration or internet relay. The local solo and practice modes retain their separate existing cart physics and local wallet. Escape releases the mouse but does not pause a shared match. The shared shopper rig displays the selected shopper and both cosmetic IDs registered at join. The host sends the branch with the roster and match start. Each client uses its own completed-order count to mark its next house. The host validates the address independently for each driver. Read [Locker room](locker.md) for save and ownership limits.

The GitHub validation workflow includes two- and four-process localhost integration tests covering real input packets, host-side collection, delivery, earnings, final standings, rematches, stale-match input rejection, bounded snapshot round trips, and voluntary departure during an active replay. A departing shopper is removed from scoring while remaining shoppers retain their original slots until the next lobby. A manual LAN playtest with friends is still needed.

Completed party results now credit the local wallet once per randomly identified match; solo and party best scores are separate. The host can return all connected players to the lobby for another match without reconnecting. This is local progress only and intentionally not an anti-cheat online economy.

The LAN host lobby displays private IPv4 candidates detected on local adapters, never the loopback address. This LAN hint stays on the host. Guests receive the roster and selected order size. Packaged builds show a short commit ID for comparison. Use matching versions on all PCs.

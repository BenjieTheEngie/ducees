# Duckees

A work-in-progress 3D arcade supermarket party game inspired by the team's Milanote design notes. Race through a five-minute match, fill randomized grocery orders, check out, drive a delivery van to the marked drop-off, and earn more than the other shoppers.

## Play

1. Pull the latest `master` branch from GitHub.
2. Open the repository-root `project.godot` with Godot 4.7.2 (not the nested legacy prototype).
3. Press F5 and choose a five-minute match, Practice, Van Rally, Private party, or Locker room.

Choose Market (8 aisles), Harbor (12) or Depot (16) beside the order size. The host chooses the branch before opening a party. In the locker, the gold selector changes the shopper. Save with **Equip look**.

**Van Rally** runs all seven routes against a red van without shopping. Follow the gold line and aim for the ring. Press **F** with a rival behind you to drop a banana peel. [Driving guide](docs/delivery_driving.md)

### Windows playtest

The private validation workflow packages a Windows x64 ZIP when run manually or on a master commit containing `[playtest]`. Use the artifact from a successful run. The build code on each lobby should match. Extract the full archive and keep Duckees.exe, Duckees.pck, webrtc_native.gdextension and the DLL together. [START-HERE](docs/playtest.txt) covers controls and a two-to-four-PC playtest. The executable is unsigned. The build uses the official engine template and ships its notices.

### Private multiplayer

- All players should run the same commit.
- **Online P2P for two Windows players** — Open Private party and click Online P2P. Host creates and copies an invite. Guest pastes the invite, copies the reply and sends it back. Host pastes the reply. Exchange complete codes privately with a trusted friend. Both codes include network addresses.
- **LAN for 2–4 players** — Host opens a party on UDP port **24567**. Friends enter the host's LAN IP from the lobby and the same port.
- Once both shoppers appear, the host chooses order size and starts the match.
- Complete the match to receive individual local wallet earnings. The host may select Next Match to keep the party connected.
- The online test uses WebRTC with Cloudflare STUN and no relay. Some network pairs cannot connect directly. [Setup and troubleshooting](docs/multiplayer_design.md)

### Controls

| Input | Action |
| --- | --- |
| W / S | Forward / reverse |
| A / D | Steer |
| Hold Shift while moving forward | Sprint with a cart for up to three seconds |
| Mouse | Look and steer while shopping |
| F | Use a shopping power in a party or drop a peel while driving |
| V | Toggle first-person and trailing camera while shopping |
| M | Show or hide the live map |
| Q / E or drag | Rotate your shopper in the locker |
| Esc | Pause solo / release mouse in a party (clock continues) |

## Prototype scope

- Five-minute repeatable shopping, checkout, load van, drive and drop-off cycle.
- 24 grocery types, original low-poly product models, stocked shelves and seeded aisle changes.
- Aisle signs, department counters and a shared live map with nearest-item bearings, active checkout lanes and delivery targets.
- [Busy aisles](docs/store_variants.md) with three shoppers, six stock workers and 20 to 28 striped cases per timed match. Practice retains its quieter floor.
- Shared sprint meter for solo and parties, plus competitive energy drinks, spills and quack blasters in parties.
- Independent earnings, standings with shared ties, saved local wallet and replay.
- [Locker room](docs/locker.md) with male and female shoppers, 15 original hats, a bare-head option, eight store uniforms, earned-cash purchases, a pinned savings goal, 3D preview and visible party outfits.
- Arcade cart momentum and delivery van steering.
- Compact host-authoritative multiplayer snapshots, smoother remote shopper motion, and graceful mid-match departures.

Current multiplayer is host-authoritative; solo uses an independent rigid cart and parties use a combined shopper and basket collision body. There is no trusted online economy, public matchmaking, persistent server or Steam integration. Manual LAN playtesting, local movement prediction, final art/music, additional maps and balance work are outstanding.

## Verification

GitHub Actions runs Godot 4.7.2 headlessly on an isolated active-project copy. It tests invite handling, practice, solo delivery, host authority, real ENet peers, seeded variation, power-ups, movement, and a scripted shopping-to-delivery drive. Playtest builds repeat the drive against the exported pack and test two Windows release processes over WebRTC. Visual quality, comfort and network latency still need manual testing.

See [design reference](docs/milanote_design.md), [multiplayer](docs/multiplayer_design.md), and [cart motion](docs/cart_motion.md).

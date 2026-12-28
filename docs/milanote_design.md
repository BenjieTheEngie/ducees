# Duckees design reference (Milanote screenshots)

## Intended match loop
Random shopping list -> pseudo-random supermarket with obstacles and NPCs -> fill cart and sabotage friends -> checkout -> drive off to deliver and earn money -> new list -> repeat for about five minutes -> highest money total wins. Match earnings are take-home money for between-game purchases.

## MVP and direction
Peer-to-peer hosting, cart driving and maneuvering (speed, drifting, momentum, unwieldy cart), static and player-placed obstacles, wandering NPCs, one supermarket map, arcade weapons. Use original simple low-poly/voxel products, human grocery/delivery uniform player models, comedic duck mascot, silly chaotic tone; elevator/yacht rock and faster light rock.

## Undecided ideas
Weapon purchase versus discovery; economy structure and bonuses; hats/cart customization and unlockable stores; global announcements; specific powerups; optional comedic driving experience. Do not treat these as final decisions.

## Current implementation decisions
Main local match uses a five-minute countdown, 3/5/8 items per delivery (prior practice settings retained), and an outdoor loading bay followed by an actual arcade van-driving leg. A delivery pays $15 plus $10 per item; checkout alone does not award money. This is an explicitly provisional balancing choice. Scores and take-home wallet are local only; unfinished orders pay nothing. Single-order timed practice is preserved. Peer-hosted matches, seeded stocking variations, NPCs, carton obstacles, provisional power-ups, and momentum-based cart steering are implemented. Multiplayer earns local take-home cash. The locker now supports earned-cash hat and outfit purchases with a local inventory. Store unlocks, additional maps and final music/visual production remain open. All balancing values are provisional.

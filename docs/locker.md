# Locker room

Choose Male or Female with the gold selector below the shopper preview, then choose Equip look. Both characters are free. They share every hat, uniform, movement setting and collider. A saved look without the new field keeps the original shopper. Party peers display the selected character.

Start at the main menu. Rotate the shopper by dragging or using Q/E, the arrows, and Zoom in. Preview hats and uniforms together. Reset restores your last equipped look. Leaving the locker discards unconfirmed changes. The purchase receipt lists the cost of both pieces, excluding anything already owned. Cancel or Esc backs out without spending. Equip owned looks for free.

V changes between first person and a trailing camera while shopping or practicing. It also works in private parties. The view stays selected for this session and the delivery van temporarily takes over. In a tight space the camera retracts and hides the shopper to protect the view. First-person cart handles use the uniform's accent color. Cosmetic parts have no hitboxes, speed modifiers or scoring effects.

## Collection and pricing

There are 15 wearable hats, one bare-head option and eight uniform cuts. Duck Bill, Pond Patrol, Off Duty and the Duckees apron start unlocked. All 128 pairings can be previewed. Night Watch has two orbiting gulls. Price Regent has orbiting price tags. All art is original geometry. The store uniforms use fictional names and distinct cuts, badges, colors and motifs. They are not licensed store merchandise.

| Uniform | Design |
| --- | --- |
| Duckees | House apron with duck patch, contrast piping and split pocket |
| Blue Summit | Blue supermarket vest over a white polo |
| Orchard Row | Plum and leaf-green produce smock |
| Sunspur | Red travel-stop shirt with western yoke and brass belt |
| Daybreak | Green convenience-store jacket with citrus chest stripes |
| Harbor Catch | Yellow waterproof bib over a striped seafood shirt |
| Cranberry Co. | Red checked flannel and work straps |
| Night Freight | Reflective night crew jacket and cargo pockets |

One completed quick order earns $45, standard earns $65 and marathon earns $95. Five-minute solo and private party results credit the wallet. Practice remains a time trial. Prices are provisional and use earned local currency only. There are no rolls or stat advantages.

## Saving for an item

Select a locked hat or uniform, then Track hat or Track uniform. The goal button at the top of the locker reopens that item with your equipped pieces. Pinning another item replaces the previous goal. Unpin goal removes it. The store shows the cost of the complete preview while the goal tracks just one piece. Solo and party results show the amount remaining after the payout. Reaching the price requires a confirmed purchase to equip it. Buying the pinned piece clears the goal.

The first paid hat costs $650. The two animated hats, Night Watch and Price Regent, cost $9,000 and $12,000. Uniforms cost $1,250 to $6,000. The four free choices and all previously purchased pieces are preserved. From zero, Price Regent takes 185 Standard deliveries at $65 each. Cash is awarded at the end of the match for completed deliveries only.

## Persistence and multiplayer

The existing user://duckees_match_records.cfg profile retains its wallet, scores and party receipts. The closet section stores owned IDs and wearing stores the equipped IDs. A purchase reloads the file, checks all IDs and the quoted price, stages a file beside it, then replaces the profile. Avoid running multiple writable game sessions on the same OS profile. Local saves are editable.

Parties send only the two item IDs to the host at join. Host sanitizes them by catalog and sender and relays them in the reliable lobby and match-start messages. No cosmetic fields are added to regular movement snapshots. Ownership remains local. A modified client could claim a valid item it does not own. Update all peers to the same build. Current parties cannot change clothes mid-match.

## Implementation

- game/wardrobe.gd owns item metadata, validation and checkout.
- store/props/mesh_batch.gd bakes flat-shaded surfaces. hat_art.gd and shopper_art.gd cache meshes and share them between gameplay and the preview.
- store/shopper_view.gd provides camera switching and occlusion handling.
- ui/wardrobe.gd and ui/turntable.gd handle browsing and the isolated 3D previews.
- tests/test_wardrobe.gd exercises the catalog, both poses, save integrity, purchase UI and camera transitions. tests/smoke_four_players.gd verifies party looks across real peers and rematches.

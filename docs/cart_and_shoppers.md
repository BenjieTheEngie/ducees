# Visible cart contents and shopper obstacles

- The store creates an InventoryDisplay child of the existing cart body. It mirrors collected product IDs using the shared original-product catalog, with eight small visual slots. It never owns inventory or physics, and disappears when the round scene is replaced.
- Three low-poly duck shoppers follow simple, explicit waypoint loops in the cross aisle, bakery-side corridor and entrance corridor. They are solid local walking obstacles on the environment layer, but cannot collect groceries. This is not a navigation mesh or networked NPC system.
- The stocked shelf displays remain intact. Collection removes the requested marker and shows a scaled copy in the cart.
- The headless smoke test checks cart contents, shopper movement and replay reset. Visual clipping, cart collisions and NPC pacing still require a local playtest.

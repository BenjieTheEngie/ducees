# Visible cart contents and shopper obstacles

- The store creates an InventoryDisplay child of the existing cart body. It mirrors collected product IDs using the shared original-product catalog, with eight small visual slots. It never owns inventory or physics, and disappears when the round scene is replaced.
- Three human shoppers loop through the entrance, cross aisle and bakery. Timed modes add six stock workers with short crossing routes. NPCs are solid and cannot collect groceries. In a party the host simulates them and shares their positions and headings.
- The stocked shelf displays remain intact. Collection removes the requested marker and shows a scaled copy in the cart.
- The headless smoke test checks cart contents, shopper movement and replay reset. Visual clipping, cart collisions and NPC pacing still require a local playtest.

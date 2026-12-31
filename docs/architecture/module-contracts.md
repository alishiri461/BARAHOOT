# Module contracts

| Module | Owns | Must not own |
|---|---|---|
| Player | Input, movement, camera, animation | Inventory persistence or UI |
| Combat | Attack, hit validation, damage payloads | UI implementation |
| Survival | Health, hunger, thirst rules | HUD layout |
| Inventory | Slots, stacks, capacity, transfers | Crafting recipes |
| Crafting | Recipe validation and transaction | Low-level UI |
| Building | Placement validation and construction | World UI |
| World | Entities, spawning, interaction routing | UI widgets |
| AI | Perception, navigation, enemy state | Player input |
| Save | Versioned serialization and storage | Gameplay decisions |

Command flow: UI -> application command -> domain service -> state change -> signal -> UI refresh.

Crafting transaction: resolve recipe -> validate schema/ingredients/capacity -> consume -> produce -> emit event. On failure before commit, inventory remains unchanged.

Save data must include schema version and timestamp; validate types, ranges and IDs; write through a temporary file and replace atomically; never load arbitrary script paths from save data.
